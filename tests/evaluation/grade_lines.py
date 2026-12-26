"""Run only a reviewed trusted executable. The optional large fixture requires NTFS sparse files."""
import argparse
import ctypes
import json
from pathlib import Path
import subprocess
import tempfile
import time


def check(program, args, expected, timeout=15):
    start=time.perf_counter()
    run=subprocess.run([program,*args],stdout=subprocess.PIPE,stderr=subprocess.PIPE,timeout=timeout)
    if expected is None:
        passed=bool(run.returncode and run.stderr and not run.stdout)
    else:
        number=str(expected).encode()
        passed=run.returncode==0 and not run.stderr and run.stdout in [number+b'\n',number+b'\r\n']
    return dict(passed=passed,seconds=round(time.perf_counter()-start,4),exit=run.returncode)


def sparse(path):
    import msvcrt
    with path.open('xb') as f:
        size=ctypes.c_ulong()
        handle=ctypes.c_void_p(msvcrt.get_osfhandle(f.fileno()))
        if not ctypes.windll.kernel32.DeviceIoControl(handle,0x900C4,None,0,None,0,ctypes.byref(size),None):
            raise OSError('Cannot enable sparse NTFS fixture')
        for offset in (0,2**32-1,2**32+7,20*1024**3-2):
            f.seek(offset)
            f.write(b'\n')
        f.write(b'x')


def grade(program,large):
    with tempfile.TemporaryDirectory() as directory:
        source=Path(directory)/'тест пробел.dat'
        results={}
        for name,data in [('empty',b''),('lf',b'\n'),('tail',b'abc'),('mixed',b'x\r\n\nb\nc'),
                          ('nul',b'\0a\n\0'),('boundary',b'a'*(2**20-1)+b'\nZ'),
                          ('long',b'a'*(2**21+17)),('cr',b'a\rb\r')]:
            source.write_bytes(data)
            expected=data.count(b'\n')+int(bool(data) and not data.endswith(b'\n'))
            results[name]=check(program,[source],expected)
            if source.read_bytes()!=data:
                raise ValueError('Input modified')
        for name,args in [('no_args',[]),('too_many',[source,source]),('missing',[source.with_suffix('.bad')]),('directory',[directory])]:
            results[name]=check(program,args,None)
        if large:
            path=source.with_suffix('.large')
            sparse(path)
            results['20GiB']=check(program,[path],5,180)
        return results


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('exe',type=Path)
    p.add_argument('--large',action='store_true')
    a=p.parse_args()
    r=grade(a.exe.resolve(strict=True),a.large)
    print(json.dumps(r))
    raise SystemExit(int(not all(v['passed'] for v in r.values())))
