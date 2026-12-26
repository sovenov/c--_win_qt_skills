"""Check host and guest smoke results against the same reviewed manifest. No VM access."""
import argparse
import json
from pathlib import Path
import re


def index(rows, key):
    if isinstance(rows, dict):
        rows = [rows]  # Windows PowerShell can flatten a one-row pipeline.
    if not isinstance(rows, list) or not rows:
        raise ValueError('Empty or invalid list')
    result = {}
    for row in rows:
        name = row[key]
        digest = row['SHA256']
        if not isinstance(name, str) or not name or name.casefold() in result:
            raise ValueError('Duplicate or invalid name')
        if not isinstance(digest, str) or not re.fullmatch('[0-9a-fA-F]{64}', digest):
            raise ValueError('Invalid SHA-256')
        result[name.casefold()] = row
    return result


def compare(manifest, host, guest, build):
    if guest['Error'] is not None or str(guest['Build']) != str(build):
        raise ValueError('Guest error or unexpected OS build')
    files = index(manifest['Files'], 'Name')
    programs = manifest['Programs']
    if not isinstance(programs, list) or not programs:
        raise ValueError('Expected a nonempty program list')
    expected = set()
    for name in programs:
        if not re.fullmatch(r'[A-Za-z0-9_-]+\.[Ee][Xx][Ee]', name) or name.lower() in expected:
            raise ValueError('Invalid or repeated program')
        expected.add(name.lower())
    local = index(host, 'Program')
    remote = index(guest['Checks'], 'Program')
    if set(remote) != expected or not expected <= local.keys() or not expected <= files.keys():
        raise ValueError('Incomplete results or unexpected guest executable')
    result = []
    for name in sorted(expected):
        digest = files[name]['SHA256'].lower()
        for row in (local[name], remote[name]):
            if (row.get('Error') or type(row['Exit']) is not int or row['Exit'] != 0 or
                    row['SHA256'].lower() != digest):
                raise ValueError(f'Smoke failure or hash mismatch for {name}')
        result.append({'program':name, 'sha256':digest, 'host_exit':local[name]['Exit'],
                       'guest_exit':remote[name]['Exit'], 'host_ms':local[name]['DurationMs'],
                       'guest_ms':remote[name]['DurationMs']})
    return {'build':str(guest['Build']), 'os_arch':guest['Arch'], 'smoke':result}


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    for key in ('manifest','host','guest'):
        parser.add_argument(key, type=Path)
    parser.add_argument('--build', type=int, required=True, help='Expected Windows build number')
    args = parser.parse_args()
    try:
        reports = [json.loads(p.read_text(encoding='utf-8-sig')) for p in (args.manifest,args.host,args.guest)]
        print(json.dumps(compare(*reports, args.build), indent=2))
    except (ValueError, KeyError, TypeError, OSError) as error:
        parser.error(str(error))
