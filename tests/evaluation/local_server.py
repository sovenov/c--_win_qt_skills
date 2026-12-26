"""Short-lived, authenticated llama.cpp server for the offline comparison."""
from concurrent.futures import ThreadPoolExecutor
from contextlib import contextmanager
from hashlib import sha256
from http.client import HTTPConnection
import json
import os
from pathlib import Path
import secrets
import socket
import subprocess
import time


def digest(path):
    hasher = sha256()
    with path.open('rb') as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b''):
            hasher.update(block)
    return hasher.hexdigest()


def save(path, data):
    path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')


def read(path):
    return json.loads(path.read_text(encoding='utf-8'))


class Client:
    def __init__(self):
        self.key = secrets.token_hex(32)
        with socket.socket() as sock:
            sock.bind(('127.0.0.1', 0))
            self.port = sock.getsockname()[1]

    def request(self, path, data=None):
        # No HTTP proxies, redirects, URL arguments or remote fallback.
        conn = HTTPConnection('127.0.0.1', self.port, timeout=180)
        try:
            conn.request('GET' if data is None else 'POST', path,
                         None if data is None else json.dumps(data).encode(),
                         {'Authorization': 'Bearer ' + self.key, 'Content-Type': 'application/json'})
            reply = conn.getresponse()
            body = reply.read()
            if reply.status != 200:
                raise RuntimeError(reply.status, body[:500])
            return json.loads(body)
        finally:
            conn.close()

    def ask(self, system, prompt, limit, schema=None):
        options = dict(model='local', seed=14393, temperature=0, max_tokens=limit,
                       cache_prompt=False, stream=False, chat_template_kwargs={'enable_thinking': False},
                       messages=[dict(role='system', content=system), dict(role='user', content=prompt)])
        if schema:
            options['response_format'] = dict(type='json_schema', json_schema=dict(name='result', schema=schema))
        start = time.perf_counter()
        data = self.request('/v1/chat/completions', options)
        elapsed = time.perf_counter() - start
        choice = data['choices'][0]
        text = choice['message']['content'].strip()
        if not text:
            raise ValueError('Empty answer')
        return dict(text=json.loads(text) if schema else text, finish=choice['finish_reason'],
                    input_tokens=data['usage']['prompt_tokens'], output_tokens=data['usage']['completion_tokens'],
                    seconds=round(elapsed, 4))


@contextmanager
def serve(executable, model, directory, slots, context):
    client = Client()
    command = [str(executable.resolve(strict=True)), '-m', str(model.resolve(strict=True)),
               '--host', '127.0.0.1', '--port', str(client.port), '--api-key', client.key,
               '--offline', '--no-webui', '--no-slots', '--alias', 'local', '--reasoning', 'off',
               '--no-cache-prompt', '--cache-ram', '0', '--no-context-shift', '--parallel', str(slots),
               '--ctx-size', str(slots * context), '--flash-attn', 'on', '-ngl', 'all', '-t', '4']
    env = {k: v for k, v in os.environ.items() if not k.startswith('LLAMA_ARG_')}
    with (directory / 'server.log').open('ab') as log:
        process = subprocess.Popen(command, stdin=subprocess.DEVNULL, stdout=log, stderr=log,
                                   cwd=directory, env=env, creationflags=getattr(subprocess, 'CREATE_NO_WINDOW', 0))
        try:
            for _ in range(300):
                if process.poll() is not None:
                    raise RuntimeError('Server stopped, check private server.log')
                try:
                    if client.request('/health')['status'] == 'ok':
                        break
                except (OSError, RuntimeError):
                    time.sleep(.5)
            else:
                raise TimeoutError('Server startup')
            client.ask('Reply briefly.', '2+3=?', 12)  # Exclude warm-up from trial measurements.
            with ThreadPoolExecutor(max_workers=slots) as pool:
                yield client, pool
        finally:
            if process.poll() is None:
                process.terminate()
                process.wait(timeout=30)
