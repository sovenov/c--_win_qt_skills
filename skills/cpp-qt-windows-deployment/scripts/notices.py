"""Draft an inventory and copy selected upstream texts. Review before distribution."""
import argparse
import hashlib
import json
import re
import shutil
from pathlib import Path

BASE = '51e91c73abacab81e64efd01bf95794e79c0e605ad80947a024769f0dd620a32'


def draft(stage, source, output, component, archive=None, recipe=None):
    source = source.resolve(strict=True)
    if not re.search(r'(?m)^MODULE_VERSION\s*=\s*5\.15\.19\s*$', (source/'.qmake.conf').read_text()):
        raise ValueError('Expected qtbase 5.15.19 sources')
    selected, candidates = {}, {}
    for file in (source/'src').rglob('qt_attribution.json'):
        # A few packaged records contain literal line breaks inside copyright strings.
        records = json.loads(file.read_text(encoding='utf-8-sig'), strict=False)
        for rec in records if isinstance(records, list) else [records]:
            key = rec['Id']
            candidates[key] = [rec['Name'], rec.get('LicenseId'), rec.get('QtUsage')]
            if key in component:
                if not re.fullmatch(r'[A-Za-z0-9_-]+', key):
                    raise ValueError('Invalid component identifier')
                selected[key] = (file.parent, rec)
    if set(component) - selected.keys():
        raise ValueError('Unknown attribution IDs: ' + str(set(component) - selected.keys()))
    inventory = {p.relative_to(stage).as_posix(): hashlib.sha256(p.read_bytes()).hexdigest()
                 for p in stage.rglob('*') if p.is_file()}
    if not inventory:
        raise ValueError('Empty stage')
    output.mkdir()
    texts = output / 'licenses'
    texts.mkdir()
    for name in 'LICENSE.GPL3', 'LICENSE.LGPL3':
        shutil.copyfile(source/name, texts/name)
    todo = ['Check embedded components, matching sources, patches, runtime terms, replacement and delivery.']
    lines = ['Qt 5.15.19 Open Source', 'Copyright The Qt Company Ltd. and contributors.',
             'This software uses Qt under GNU LGPL version 3 for eligible modules.',
             'See licenses/LICENSE.LGPL3 and licenses/LICENSE.GPL3.']
    for key, (folder, rec) in sorted(selected.items()):
        credit = rec.get('Copyright','')
        lines.extend(['', rec['Name']+' '+str(rec.get('Version','')), rec['License'],
                      '\n'.join(credit) if isinstance(credit, list) else credit])
        name = rec.get('LicenseFile')
        if key == 'libjpeg':
            for extra in ('COPYRIGHT.txt','ijg-license.txt','LICENSE','README.ijg'):
                shutil.copyfile(folder/extra, texts/('libjpeg-'+extra))
                lines.append('See licenses/libjpeg-'+extra)
            continue
        if rec.get('LicenseId') == 'Apache-2.0' and not name:
            shutil.copyfile(Path(__file__).resolve().parents[1]/'assets/Apache-2.0.txt', texts/'Apache-2.0.txt')
            lines.append('See licenses/Apache-2.0.txt')
            todo.append('Check for additional NOTICE material for ' + key)
            continue
        if not name and rec.get('License') == 'Public Domain' and credit:
            continue
        if not name:
            todo.append('Collect complete upstream notice for ' + key)
            continue
        text = (folder/name).resolve(strict=True)
        if source not in text.parents:
            raise ValueError('Attribution path escapes Qt sources')
        shutil.copyfile(text, texts/(key+'.txt'))
        lines.append('See licenses/'+key+'.txt')
    if archive:
        if hashlib.sha256(archive.read_bytes()).hexdigest() != BASE:
            raise ValueError('Unrecognized qtbase source archive')
        shutil.copyfile(archive, output/'qtbase-everywhere-opensource-src-5.15.19.tar.xz')
    else:
        todo.append('Supply corresponding source or a documented valid delivery method')
    if recipe:
        build = json.loads(recipe.read_text(encoding='utf-8-sig'))
        if build.get('version')!='5.15.19' or build.get('edition')!='OpenSource':
            raise ValueError('Review the kit recipe')
        build.pop('prefix',None)  # Do not publish a local account path.
        (output/'recipe.json').write_text(json.dumps(build,indent=2),encoding='utf-8')
        series = Path(__file__).resolve().parents[1]/'assets/security'
        expected = build.get('security', {})
        if (expected.get('series') == hashlib.sha256((series/'series.json').read_bytes()).hexdigest()
                and expected.get('patch') == hashlib.sha256((series/'qtbase.patch').read_bytes()).hexdigest()):
            scripts = output/'scripts'
            scripts.mkdir()
            for script in ('Build-Qt.ps1','Toolchain.ps1','Portable.ps1','Security.ps1'):
                shutil.copyfile(Path(__file__).with_name(script), scripts/script)
            shutil.copytree(series, output/'assets/security')
            lines.append('Qt source changes: assets/security/series.json and qtbase.patch. '
                         'See scripts/Build-Qt.ps1 for the Software-specific changes.')
        else:
            todo.append('Supply the matching historical build scripts and exact patches for this recipe')
    (output/'THIRD_PARTY_NOTICES.txt').write_text('\n'.join(lines)+'\n',encoding='utf-8')
    result = dict(status='review',inventory=inventory,candidates=candidates,selected=sorted(selected),todo=todo)
    (output/'dependencies.json').write_text(json.dumps(result,indent=2),encoding='utf-8')
    return result


if __name__ == '__main__':
    p = argparse.ArgumentParser(description=__doc__)
    for arg in ('stage','source','output'):
        p.add_argument(arg,type=Path)
    p.add_argument('--archive',type=Path)
    p.add_argument('--recipe',type=Path)
    p.add_argument('--component',action='append',default=[])
    try:
        print(json.dumps(draft(**vars(p.parse_args()))['todo']))
    except (KeyError, ValueError, OSError) as exc:
        p.error(str(exc))
