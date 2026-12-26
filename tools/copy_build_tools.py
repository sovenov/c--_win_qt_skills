"""Prepare the private build-device bundle on an already licensed machine."""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path
import re
import shutil
import tempfile


def prepare(vc: Path, crt: Path, kits: Path, sdk: str, destination: Path):
    if not re.fullmatch(r"14\.4[0-4]\.\d+", vc.name) or not re.fullmatch(r"10\.0\.26100\.0",sdk):
        raise ValueError("This release is for MSVC v143 (14.4x) and Windows SDK 10.0.26100.0")
    if not re.fullmatch(r"14\.4[0-4]\.\d+", crt.name):
        raise ValueError("Need the v143 runtime")
    if destination.exists():
        raise FileExistsError(destination)
    plan = [(vc/"include", "vc/include"), (kits, "w")]
    for arch in ("x64","x86"):
        plan.extend([(vc/"bin"/"Hostx64"/arch, "vc/bin/Hostx64/"+arch),
                     (vc/"lib"/arch,"vc/lib/"+arch),
                     (crt/arch/"Microsoft.VC143.CRT",f"redist/{arch}/Microsoft.VC143.CRT")])
    # Copy the installed Windows kit intact, with notices and licences. Store no host paths.
    manifest = dict(format=1,toolset="v143",compiler=vc.name,redist=crt.name,sdk=sdk,files={})
    with tempfile.TemporaryDirectory(dir=destination.parent,prefix=".ms-") as temp:
        folder = Path(temp)/"ms"
        for src, name in plan:
            if not src.is_dir():
                raise FileNotFoundError(src)
            print("Preparing",name,flush=True)
            for old in sorted(src.rglob("*")):
                if old.is_symlink() or (hasattr(old,"is_junction") and old.is_junction()):
                    raise ValueError(f"Unexpected link {old.name}")
                if not old.is_file():
                    continue
                if old.suffix.lower() in {".pfx",".key",".pem",".p12",".user"}:
                    raise ValueError(f"Review private material {old.name}")
                new=folder/name/old.relative_to(src)
                new.parent.mkdir(parents=True,exist_ok=True)
                shutil.copyfile(old,new)
                digest=hashlib.sha256()
                with new.open("rb") as stream:
                    for buf in iter(lambda: stream.read(1024*1024), b""):
                        digest.update(buf)
                manifest["files"][new.relative_to(folder).as_posix()]=digest.hexdigest()
        if f"w/Licenses/{sdk}/sdk_license.rtf" not in manifest["files"]:
            raise ValueError("Missing Windows SDK licence")
        (folder/"toolchain.json").write_text(json.dumps(manifest,indent=1,sort_keys=True)+"\n",encoding="utf-8")
        (folder/"PRIVATE.txt").write_text(
            "Private build devices only. Do not publish or redistribute this directory.\n"
            "Microsoft Diagnostic and Build Tools terms: https://visualstudio.microsoft.com/license-terms/\n"
            f"Windows SDK terms: w/Licenses/{sdk}/sdk_license.rtf\n",encoding="ascii")
        folder.rename(destination)
    print("Private toolchain files:",len(manifest["files"]))


if __name__ == "__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    for flag in ("vc","crt","kits","destination"):
        parser.add_argument("--"+flag,required=True,type=Path)
    parser.add_argument("--sdk",required=True)
    args=parser.parse_args()
    prepare(**vars(args))
