"""Inspect a complete staged tree. Requires pefile. Never loads a DLL."""
import argparse
import hashlib
import json
import re
import sys
from pathlib import Path

import pefile
from check_imports import analyze

# Earliest client builds, deliberately small. Check exports for everything else.
FLOORS = {'SetProcessDpiAwarenessContext': 15063, 'GetDpiForWindow': 14393,
          'GetSystemMetricsForDpi': 14393, 'SetThreadDpiAwarenessContext': 14393,
          'GetSystemDpiForProcess': 17134, 'GetDpiFromDpiAwarenessContext': 17134,
          'SetThreadDescription': 14393, 'SetThreadInformation': 9200}
GPL = {'qt5charts', 'qt5datavisualization', 'qt5virtualkeyboard', 'qt5purchasing',
       'qt5networkauth', 'qt5quick3d', 'qt5lottie', 'qt5quicktimeline'}
QTBASE = {'core','gui','widgets','concurrent','sql','network','printsupport','xml','opengl','dbus'}
LOADERS = {'GetProcAddress','LoadLibraryW','LoadLibraryA','LoadLibraryExW','LoadLibraryExA'}
GRAPHICS = re.compile(r'^(?:d3d\w*|dxgi\w*|dxcore|d2d\w*|dcomp|opengl\w*|glu32|libegl|libgles\w*|vulkan\w*(?:-\d+)?)\.dll$',re.I)
NONSTATIC = re.compile(r'^(?:qt[56]|msvcp\d|msvcr\d|vcruntime|concrt|vccorlib|ucrtbase|api-ms-win-crt|libgcc|libstdc\+\+)',re.I)


def binary_info(path):
    with pefile.PE(str(path), fast_load=True) as pe:
        pe.parse_data_directories(directories=[pefile.DIRECTORY_ENTRY['IMAGE_DIRECTORY_ENTRY_RESOURCE']])
        version = None
        if getattr(pe, 'VS_FIXEDFILEINFO', None):
            info = pe.VS_FIXEDFILEINFO[0]
            version = [info.FileVersionMS >> 16, info.FileVersionMS & 65535, info.FileVersionLS >> 16]
        return pe.FILE_HEADER.Machine, version


def audit(root, arch, *, gui=False, sqlite=False, images=(), qml=(), reference=None, single_exe=False, software=False,
          schema=None, strict=False, label='', build=14393, full=False):
    root = root.resolve(strict=True)
    if not root.is_dir():
        raise ValueError('Expected a staging directory')
    errors, reviews, files, imports = [], [], [], []
    binaries = sorted(p for p in root.rglob('*') if p.suffix.lower() in {'.dll', '.exe'} and p.is_file())
    if not binaries:
        raise ValueError('No EXE or DLL in stage')
    paths = {p.relative_to(root).as_posix().lower() for p in binaries}
    if single_exe:
        if len(binaries)!=1 or binaries[0].suffix.lower()!='.exe' or len(list(root.iterdir()))!=1:
            errors.append('Single EXE must be the only file in the staging directory')
        reviews.append('Test built-in plugins, dynamically loaded code and licence/relink materials separately.')
    needed = set() if single_exe else {'qt5core.dll'}
    if gui and not single_exe:
        needed.update({'qt5gui.dll','platforms/qwindows.dll'})
    if sqlite and not single_exe:
        needed.update({'qt5sql.dll','sqldrivers/qsqlite.dll'})
    for plugin in (() if single_exe else images):
        needed.add('imageformats/' + plugin.lower() + '.dll')
    for name in (() if single_exe else qml):
        if not re.fullmatch(r'[\w.]+', name) or '..' in name:
            raise ValueError('Expected QML module name')
        parts = name.split('.')
        if len(parts) > 1 and parts[-1].isdigit():
            parts[-2:] = ['.'.join(parts[-2:])]
        module = '/'.join(parts)
        if not any((root / sub / module / 'qmldir').is_file() for sub in ('', 'qml')):
            errors.append('Missing qmldir for ' + name)
    for name in sorted(needed - paths):
        errors.append('Missing ' + name)
    machine = {'x64': 0x8664, 'x86': 0x14c}[arch]
    for file in binaries:
        rel = file.relative_to(root).as_posix()
        if software and GRAPHICS.fullmatch(file.name):
            errors.append('Unexpected graphics payload ' + rel)
        stem = file.stem.lower()
        qt = stem.startswith(('qt5','qt6'))
        plugin = file.parent.name.lower() in {'platforms','sqldrivers','imageformats','styles','iconengines',
                                              'bearer','platformthemes','printsupport','tls','generic'}
        cpu, version = binary_info(file)
        if cpu != machine:
            errors.append('Wrong architecture ' + rel)
        if qt or plugin:
            if version != [5,15,19] or stem.startswith('qt6'):
                errors.append('Unexpected Qt version ' + rel)
        if (qt and stem.endswith('d') and stem[3:-1] in QTBASE) or (
                plugin and stem in {'qwindowsd','qsqlited','qjpegd','qgifd','qicod','qdirect2dd'}) or re.fullmatch(r'(?:msvcp|vcruntime|concrt)140(?:_\w+)?d|ucrtbased', stem):
            errors.append('Possible debug runtime ' + rel)
        if stem in GPL:
            errors.append('GPL-only Open Source candidate, review before proprietary distribution: ' + rel)
        if qt and stem[3:] not in QTBASE:
            reviews.append('Check module licence ' + rel)
        files.append(dict(file=rel, machine=hex(cpu), version=version,
                          sha256=hashlib.sha256(file.read_bytes()).hexdigest()))
    report = analyze(binaries, [reference] if reference else [], bundle=root,
                     schema=schema, strict=strict, label=label)
    if not reference:
        reviews.append('No target export set. OS and CRT availability unproven.')
    for image in report['images']:
        name = Path(image['path']).relative_to(root).as_posix()
        unresolved, late, runtime = set(), set(), set()
        if image['counts'].get('empty'):
            reviews.append(name + ' has no readable imports')
        missing_qt, forbidden, modules = set(), set(), set()
        for row in image['imports']:
            dll, symbol = row['module'], row['symbol']
            modules.add(dll)
            if software and GRAPHICS.fullmatch(dll):
                forbidden.add(f"{name}: {row['kind']} graphics import {dll}")
            if single_exe and NONSTATIC.match(dll):
                forbidden.add(f"{name}: {row['kind']} external runtime {dll}")
            key = f'{name} -> {dll}!{symbol}'
            if row['kind']=='direct' and dll.startswith(('qt5','qt6')) and dll not in paths:
                missing_qt.add(dll)
            if row.get('severity') == 'error':
                errors.append(key + ' ' + row['result'])
            elif row.get('severity') == 'review':
                unresolved.add(dll + ':' + row['result'])
            if dll.startswith(('msvcp','vcruntime','concrt','ucrt','api-ms-win-crt')):
                runtime.add(dll)
                if re.fullmatch(r'(?:(?:msvcp|vcruntime|concrt)140(?:_\w+)?d|ucrtbased)\.dll', dll):
                    errors.append('Debug CRT import ' + key)
            if symbol in LOADERS:
                late.add(symbol)
            # Microsoft documents dynamic resolution in KernelBase on RS1.
            if symbol == 'SetThreadDescription' and build == 14393 and dll in ('kernel32.dll','kernelbase.dll'):
                bucket = errors if dll=='kernel32.dll' and row['kind']=='direct' else reviews
                bucket.append(key + ' on 1607 resolve from KernelBase at run time')
            if symbol in FLOORS and dll in ('user32.dll','kernel32.dll','kernelbase.dll') and build < FLOORS[symbol]:
                (reviews if row['kind'] == 'delay' else errors).append(key + f' needs build {FLOORS[symbol]}')
        errors.extend(sorted(forbidden))
        for dll in sorted(missing_qt):
            errors.append(name + ' missing required ' + dll)
        if unresolved:
            reviews.append(name + ': ' + ', '.join(sorted(unresolved)))
        if late:
            reviews.append(name + ' dynamic resolution: trace exercised features')
        imports.append(dict(image=name,counts=image['counts'],modules=sorted(modules),runtime=sorted(runtime),
                            dynamic=sorted(late), **({'rows':image['imports']} if full else {})))
    return dict(status='error' if errors else 'review' if reviews else 'static-only', reference=label,
                target=build, files=files, errors=errors, review=reviews, imports=imports)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('root', type=Path)
    parser.add_argument('--single-exe', action='store_true',help='One EXE only, no dynamic Qt or VC runtime')
    parser.add_argument('--software', action='store_true',help='Reject GPU libraries, direct and delayed imports')
    parser.add_argument('--arch', choices=('x64','x86'), default='x64')
    for switch in ('gui','sqlite','strict','full'):
        parser.add_argument('--'+switch, action='store_true')
    for key in ('images','qml'):
        parser.add_argument('--'+key, action='append', default=[])
    parser.add_argument('--reference', type=Path)
    parser.add_argument('--schema', type=Path)
    parser.add_argument('--label', default='')
    parser.add_argument('--build', type=int, default=14393)
    args = parser.parse_args()
    try:
        report = audit(**vars(args))
        print(json.dumps(report, indent=2))
        return 1 if report['errors'] else 2 if report['review'] else 0
    except (OSError, ValueError, AttributeError, pefile.PEFormatError) as exc:
        print(json.dumps({'status':'invalid','error':str(exc)}))
        return 3


if __name__ == '__main__':
    sys.exit(main())
