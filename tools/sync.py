"""Vendor runtime files into standalone skills. Check drift without writing by default."""
import argparse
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
                     'Requirements.ps1','Install-Dependencies.ps1'):
            yield DEV / 'scripts' / name, dst / 'scripts' / name
        yield DEV / 'assets/dependencies.json', dst / 'assets/dependencies.json'
        for name in ('series.json','qtbase.patch'):
            yield DEV / 'assets/security' / name, dst / 'assets/security' / name
        for name in ('kit.h', 'Kit.cmake', 'CMakeLists.txt', 'CMakePresets.json', 'kit_test.cpp','dpi.h'):
            yield DEV / 'assets/examples' / name, dst / 'assets/examples' / name
        for name in ('toolchain.md',):
            yield DEV / 'references' / name, dst / 'references' / name
    for name in ('main.cpp', 'sample.cmake'):
        yield DEV / 'assets/examples/desktop' / name, DEP / 'assets/examples/desktop' / name


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--write', action='store_true')
    write = parser.parse_args().write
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
