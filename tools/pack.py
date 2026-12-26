"""Produce three independent skill archives. Never install them or include build output."""
import argparse
from pathlib import Path
import subprocess
import sys
import zipfile

ROOT=Path(__file__).resolve().parents[1]
ALLOWED={'.md','.py','.ps1','.yaml','.json','.cmake','.txt','.cpp','.cs','.h','.qrc',
         '.css','.js','.html','.png','.iss','.patch'}


def pack(directory):
    for tool in ('sync.py','gallery_data.py'):
        subprocess.run([sys.executable, str(ROOT/'tools'/tool)],check=True)
    selected={}
    for name in ('development','ui-design','deployment'):
        d=ROOT/'skills'/('cpp-qt-windows-'+name)
        items=[]
        for p in sorted(d.rglob('*')):
            if p.is_symlink():
                raise ValueError('Unexpected link '+str(p))
            if not p.is_file() or '__pycache__' in p.parts:
                continue
            if (p.name!='LICENSE' and p.suffix not in ALLOWED) or p.stat().st_size>2**21:
                raise ValueError('Inspect unexpected content '+str(p))
            items.append(p)
        if not (d/'SKILL.md').is_file() or not (d/'agents/openai.yaml').is_file():
            raise ValueError('Missing metadata '+str(d))
        selected[d.name]=items
    directory.mkdir(parents=True,exist_ok=False)
    for name,items in selected.items():
        dest=directory/(name+'.zip')
        with zipfile.ZipFile(dest,'x',compression=zipfile.ZIP_DEFLATED) as z:
            for p in items:
                # ZIP stores local time. Keep CMake inputs in the past in every zone.
                info=zipfile.ZipInfo(p.relative_to(ROOT/'skills').as_posix(), (2026,1,1,0,0,0))
                z.writestr(info,p.read_bytes(),compress_type=zipfile.ZIP_DEFLATED)
        with zipfile.ZipFile(dest) as z:
            if z.testzip() or any(z.read(p.relative_to(ROOT/'skills').as_posix())!=p.read_bytes() for p in items):
                raise ValueError('Archive mismatch '+name)
        print(name,len(items),dest.stat().st_size)


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('output',type=Path)
    pack(parser.parse_args().output)
