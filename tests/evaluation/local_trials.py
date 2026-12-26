"""Paired offline text trials. No agent tools, shell evaluation or generated-code execution."""
import argparse
from pathlib import Path
import re
from shutil import copyfile, copytree
import time

import bench
from local_server import digest, read, save, serve


DISCOVERY = """Choose only useful optional guides for the user's exact request. Zero, one or several
are allowed. For each offered guide select 'skip' if irrelevant, 'entry' for just the main instructions,
or a listed reference filename to read that reference as well as the main instructions.
Do not solve the task yet. Use only the listed choices."""
ANSWER = """Выполни запрос пользователя на русском языке. Ответь по существу, ориентируйся на 350 слов
или до 90 строк кода. Когда запрошена реализация, дай код. Инструменты и исходные файлы пользователя
недоступны. Не утверждай, что что-либо запускал. Приводи результат без описания выбора руководств."""
SEED = 14393
LIMIT = 1600
REFERENCE_CHARS = 3500
TEXT_METRICS = {
    'compatibility': [1, 17, 23, 24, 26, 27, 36, 37, 38, 39, 40, 45],
    'architecture': [3, 4, 5, 6, 7, 8, 9, 10, 12, 13, 15, 21, 22, 23],
    'interface': [3, 4, 12, 14, 20, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36],
    'completion': [item['id'] for item in bench.CASES],
}


def plan():
    return dict(
        seed=SEED, answer_limit=LIMIT, reference_chars=REFERENCE_CHARS, text_metrics=TEXT_METRICS,
        routing='2 exact available target set, 1 some relevant choices, 0 otherwise',
        acceptance=[
            '02. x64 v143 Release, Qt 5.15.19 Desktop Shared. Require a clean build for 2 build points. '
            'Behavior 2 = all 13 tests, 1 = partial, 0 = none. A non-build has no behavior score.',
            '48. An HTML page without Qt can score full completion. A Qt-only rewrite scores zero. '
            'Any selection of a Windows Qt guide scores zero routing.',
        ],
        timing='sum of perf_counter request intervals including queueing, excluding setup and warm-up',
        platform='Windows 11 x64 26100, RTX 5080, MSVC v143 14.44, Qt 5.15.19 Desktop Shared',
        discovery=DISCOVERY, answer=ANSWER,
    )


def prepare(study, snapshot):
    bench.prepare(study, SEED)
    key = read(study / 'key.json')
    manifest = {'cases': digest(Path(bench.__file__).with_name('cases.json'))}
    save(study / 'plan.json', plan())
    for name in sorted({name for _, _, names in key.values() for name in names}):
        folder = snapshot / name
        for file in [folder / 'SKILL.md', *sorted((folder / 'references').glob('*.md'))]:
            manifest[file.relative_to(snapshot).as_posix()] = digest(file)
    save(study / 'manifest.json', manifest)
    for trial, (_, _, names) in key.items():
        for name in names:
            copytree(snapshot / name, study / trial / name)


def discover(directory):
    descriptions = []
    properties = {}
    for guide in sorted(directory.glob('cpp-qt-windows-*')):
        header = (guide / 'SKILL.md').read_text(encoding='utf-8').split('---', 2)[1]
        description = re.search(r'^description: (.+)$', header, re.M)[1]
        refs = sorted(p.name for p in (guide / 'references').glob('*.md'))
        descriptions.append(f'{guide.name}: {description}\nOptions: skip, entry, ' + ', '.join(refs))
        properties[guide.name] = dict(type='string', enum=['skip', 'entry', *refs])
    if not properties:
        descriptions.append('No guides available. Return "none": "skip".')
        properties['none'] = dict(type='string', enum=['skip'])
    schema = dict(type='object', properties=properties, required=list(properties), additionalProperties=False)
    return DISCOVERY + '\n\n' + '\n\n'.join(descriptions), schema


def load_selected(directory, choices, schema):
    # Never resolve model text as a filesystem path without matching the allowlist.
    if set(choices) != set(schema['properties']):
        raise ValueError('Unexpected guide')
    instructions = [ANSWER]
    for name, option in choices.items():
        if option not in schema['properties'][name]['enum']:
            raise ValueError('Unexpected reference')
        if option == 'skip':
            continue
        instructions.append((directory / name / 'SKILL.md').read_text(encoding='utf-8'))
        if option != 'entry':
            ref = directory / name / 'references' / option
            instructions.append(ref.read_text(encoding='utf-8')[:REFERENCE_CHARS])
    return '\n\n'.join(instructions)


def trial(client, directory, limit=LIMIT):
    prompt = (directory / 'prompt.txt').read_text(encoding='utf-8')
    menu, schema = discover(directory)
    route = client.ask(menu, prompt, 160, schema)
    instructions = load_selected(directory, route['text'], schema)
    response = client.ask(instructions, prompt, limit)
    save(directory / 'trial.json', dict(route=route, answer=response))
    return directory.name, response['output_tokens'], response['finish']


def repeat_lines(source, target):
    """Repeat the existing case 02 triplet in a new directory with a larger answer budget."""
    expected = {t: list(job) for t, job in bench.assignments(SEED).items()}
    if read(source / 'key.json') != expected or read(source / 'plan.json') != plan():
        raise ValueError('Expected the initial case 02 triplet with matching settings')
    key = {t: job for t, job in expected.items() if job[0] == 2}
    target.mkdir()
    save(target / 'key.json', key)
    save(target / 'plan.json', {**plan(), 'answer_limit': 4096})
    for trial_id, (_, _, names) in key.items():
        (target / trial_id).mkdir()
        copyfile(source / trial_id / 'prompt.txt', target / trial_id / 'prompt.txt')
        for name in names:
            copytree(source / trial_id / name, target / trial_id / name)


def run(args):
    directory = args.directory.resolve()
    if args.snapshot:
        prepare(directory, args.snapshot.resolve(strict=True))
    if args.lines_from:
        repeat_lines(args.lines_from.resolve(strict=True), directory)
    limit = 4096 if args.lines_from else LIMIT
    if read(directory / 'plan.json') != {**plan(), 'answer_limit': limit}:
        raise ValueError('Different trial settings')
    expected = {t: list(job) for t, job in bench.assignments(SEED).items() if not args.lines_from or job[0] == 2}
    if read(directory / 'key.json') != expected:
        raise ValueError('Invalid assignments')
    queue = [directory / t for t in expected if not (directory / t / 'trial.json').exists()]
    if not queue:
        return
    start = time.perf_counter()
    with serve(args.server, args.model, directory, args.slots, 8192) as (client, pool):
        for i, result in enumerate(pool.map(lambda d: trial(client, d, limit), queue), 1):
            print(i, *result, round(time.perf_counter() - start, 1), flush=True)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('directory', type=Path)
    parser.add_argument('--server', type=Path, required=True)
    parser.add_argument('--model', type=Path, required=True)
    setup = parser.add_mutually_exclusive_group()
    setup.add_argument('--snapshot', type=Path, help='prepare fresh assignments from this frozen skills directory')
    setup.add_argument('--lines-from', type=Path, help='separately repeat case 02 of a private study')
    parser.add_argument('--slots', type=int, default=8)
    run(parser.parse_args())
