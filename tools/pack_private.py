"""Append only the local licensed files to a reviewed release for personal use."""
import argparse
import hashlib
import json
from pathlib import Path
import shutil
import tempfile
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED


def assemble(source, ms, target):
    manifest=json.loads((ms/"toolchain.json").read_bytes())
    if target.exists() or target.suffix.lower() != ".zip":
        raise ValueError("Choose an unused zip path outside version control")
    target.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory(dir=target.parent) as tmp:
        out=Path(tmp)/"private.zip"
        shutil.copyfile(source,out)
        with ZipFile(out,"a",compression=ZIP_DEFLATED,compresslevel=3) as z:
            roots=[x[:-len("sdk/manifest.json")] for x in z.namelist() if x.endswith("sdk/manifest.json")]
            if len(roots)!=1:
                raise ValueError("Expected one SDK")
            prefix=roots[0]+"sdk/"
            if (prefix+"Build.cmd" not in z.namelist() or any(n.startswith(prefix+"ms/") for n in z.namelist())
                    or json.loads(z.read(prefix+"manifest.json"))["version"]!="5.15.19"):
                raise ValueError("Use the verified public release ZIP")
            for name in ["PRIVATE.txt","toolchain.json",*manifest["files"]]:
                if any(c in name for c in "\\:") or any(p in ("",".","..") for p in name.split("/")):
                    raise ValueError("Unexpected path")
                path=(ms/name).resolve(strict=True)
                if not path.is_relative_to(ms.resolve()):
                    raise ValueError("Outside private root")
                data=path.read_bytes()
                if name in manifest["files"] and hashlib.sha256(data).hexdigest()!=manifest["files"][name]:
                    raise ValueError("Changed private toolchain: "+name)
                info=ZipInfo(prefix+"ms/"+name,(2026,1,1,0,0,0))
                z.writestr(info,data,compress_type=ZIP_DEFLATED,compresslevel=3)
        with ZipFile(out) as z:
            invalid=z.testzip()
            if invalid is not None:
                raise ValueError("Invalid ZIP entry "+invalid)
        out.rename(target)


if __name__=="__main__":
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument("release",type=Path)
    cli.add_argument("destination",type=Path)
    cli.add_argument("--ms",type=Path,default=Path(__file__).resolve().parents[1]/"sdk/ms")
    cli.add_argument("--for-own-build-devices",action="store_true",required=True)
    args=cli.parse_args()
    assemble(args.release,args.ms,args.destination)
