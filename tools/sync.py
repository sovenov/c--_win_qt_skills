"""Vendor runtime files into standalone skills. Check drift without writing by default."""
import argparse
import hashlib
import json
import re
import time
import urllib.error
import urllib.request
from pathlib import Path
from shutil import copyfile

ROOT = Path(__file__).resolve().parents[1]
DEV, UI, DEP = [ROOT / 'skills' / ('cpp-qt-windows-' + part)
                for part in ('development', 'ui-design', 'deployment')]


def pairs():
    for dst in DEV, UI, DEP:
        yield ROOT / 'LICENSE', dst / 'LICENSE'
        if dst == DEV:
            continue
        for name in ('Build-Qt.ps1', 'Build-Project.ps1', 'Toolchain.ps1', 'Check-Environment.ps1',
                     'Measure-Performance.ps1','Test-BuildProfile.ps1','Security.ps1','Portable.ps1',
                     'Requirements.ps1','Install-Dependencies.ps1','Manage-Skills.ps1'):
            yield DEV / 'scripts' / name, dst / 'scripts' / name
        for name in ('dependencies.json','repository.json'):
            yield DEV / 'assets' / name, dst / 'assets' / name
        for name in ('series.json','qtbase.patch'):
            yield DEV / 'assets/security' / name, dst / 'assets/security' / name
        for name in ('kit.h', 'Kit.cmake', 'CMakeLists.txt', 'CMakePresets.json', 'kit_test.cpp','dpi.h'):
            yield DEV / 'assets/examples' / name, dst / 'assets/examples' / name
        for name in ('toolchain.md','maintenance.md'):
            yield DEV / 'references' / name, dst / 'references' / name
    for name in ('main.cpp', 'sample.cmake'):
        yield DEV / 'assets/examples/desktop' / name, DEP / 'assets/examples/desktop' / name


def companion(root=None):
    """Compare only small reviewed files at a fixed revision. No remote code runs."""
    commit = json.loads((DEV/'assets/repository.json').read_bytes())['commit']
    if not re.fullmatch(r'[0-9a-f]{40}',commit):
        raise ValueError('Invalid companion pin')
    base = f'https://raw.githubusercontent.com/sovenov/c--_win_qt_req/{commit}/sdk/'
    if root and root.name != 'sdk':
        root = root/'sdk'
    def fetch(name):
        if root:
            return (root/name).read_bytes()
        for attempt in range(3):
            try:
                with urllib.request.urlopen(base+name, timeout=30) as response:
                    if response.url != base+name:
                        raise ValueError('Unexpected redirect')
                    return response.read(1_000_000)
            except (urllib.error.URLError,TimeoutError):
                if attempt==2:
                    raise
                time.sleep(attempt+1)
    def normalize(data):
        return data.replace(b'\r\n',b'\n')
    release = {'manifest.json':DEV/'assets/dependencies.json',
               'Setup.ps1':DEV/'scripts/Install-Dependencies.ps1',
               'security/series.json':DEV/'assets/security/series.json',
               'security/qtbase.patch':DEV/'assets/security/qtbase.patch',
               'security/advisories.json':ROOT/'docs/advisories.json'}
    for name,local in release.items():
        remote=fetch(name)
        expected=local.read_bytes()
        if name.endswith('.ps1'):
            remote,expected=normalize(remote),normalize(expected)
        if remote!=expected:
            raise SystemExit('Companion drift in '+name)
    digest=hashlib.sha256(release['manifest.json'].read_bytes()).hexdigest()
    for script in ['Install-Dependencies.ps1','Portable.ps1']:
        if digest not in (DEV/'scripts'/script).read_text(encoding='utf-8'):
            raise SystemExit('Stale manifest digest in '+script)
    print('Companion files match:',root or commit)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--write', action='store_true')
    sources=parser.add_mutually_exclusive_group()
    sources.add_argument('--remote',action='store_true',help='Check the pinned companion commit via HTTPS')
    sources.add_argument('--repository',type=Path,help='Check a local companion directory')
    args=parser.parse_args()
    if args.remote or args.repository:
        companion(args.repository)
    write=args.write
    drift = []
    for source, target in pairs():
        if target.exists() and target.read_bytes() == source.read_bytes():
            continue
        if write:
            target.parent.mkdir(parents=True, exist_ok=True)
            copyfile(source, target)
        else:
            drift.append(str(target.relative_to(ROOT)))
    if drift:
        raise SystemExit('Out of sync: ' + ', '.join(drift))
