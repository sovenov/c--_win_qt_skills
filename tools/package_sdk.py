"""Assemble relocatable, hash-pinned Windows SDK archives from reviewed local inputs."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import tempfile
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parents[1]
VERSION = "5.15.19"
REVISION = "2026.12-r1"
SECURITY = ROOT/"skills/cpp-qt-windows-development/assets/security"
QT = {
    "qtbase": "51e91c73abacab81e64efd01bf95794e79c0e605ad80947a024769f0dd620a32",
    "qttools": "2694af886130d63b8a42bcd138f4035fd8108273ebd16781f87300da352f1aa6",
}
DEPS = {
    "cmake-3.31.10-windows-x86_64.zip": "13d1a463d7130df5339baedd63d8ae990aaf385062b2f42f372796143ae94086",
    "ninja-win.zip": "07fc8261b42b20e71d1720b39068c2e14ffcee6396b76fb7a795fb460b78dc65",
    "COPYING": "eb7e9ab9690124c5c9f42bdc81383d886a3dede26345b6ed15bbad7caf81f7ea",
}
PROFILES = {f"{arch}-{g}-{k}": f"{arch}-v143-release{suffix}{runtime}"
            for arch in ("x64","x86") for g,suffix in (("desktop",""), ("software","-sw"))
            for k,runtime in (("shared",""),("static","-mt"))}


def digest(data):
    return hashlib.sha256(data).hexdigest()


def pinned(path, expected):
    data = path.read_bytes()
    if digest(data) != expected:
        raise ValueError("Source hash mismatch: " + path.name)
    return data


def write_member(z, name, data):
    if not name or "\\" in name or ":" in name or any(x in ("",".","..") for x in name.split("/")):
        raise ValueError("Invalid archive path " + name)
    info = ZipInfo(name, date_time=(2026,1,1,0,0,0))
    info.create_system = 0
    info.external_attr = 0x20
    z.writestr(info, data, compress_type=ZIP_DEFLATED, compresslevel=6)


def host_tools(z, cache):
    for file, expected in DEPS.items():
        pinned(cache/file, expected)
    with ZipFile(cache/next(iter(DEPS))) as cm:
        for f in cm.namelist():
            name = f.partition("/")[2]
            # Keep the CLI and upstream licence texts. This SDK does not install a GUI.
            if not f.endswith("/") and (name in ("bin/cmake.exe", "bin/ctest.exe","bin/cmcldeps.exe") or
                    name.startswith("share/") or (name.startswith("doc/cmake/") and not name.startswith("doc/cmake/html/"))):
                write_member(z,"cmake/"+name,cm.read(f))
    with ZipFile(cache/"ninja-win.zip") as ninja:
        write_member(z,"ninja/ninja.exe",ninja.read("ninja.exe"))
    write_member(z,"ninja/COPYING",(cache/"COPYING").read_bytes())


def relocate(name, data, build):
    # Remove make-time metadata. Qt 5's installed static PRLs use $$[QT_INSTALL_LIBS].
    if name.endswith(".prl"):
        data = re.sub(rb"(?m)^QMAKE_PRL_BUILD_DIR[ \t]*=[^\n]*\n?", b"", data)
    # MSVC embeds absolute paths in __FILE__, Qt prefix strings and COFF member names.
    # Only rewrite the exact build directory, keeping byte offsets and symbol tables intact.
    for form in {str(build),build.as_posix()}:
        for enc in ("utf-8","utf-16le"):
            before = form.encode(enc)
            after = ("qt-build/" + "_" * (len(form)-9)).encode(enc)
            if len(before) != len(after):
                raise ValueError("Use an ASCII build root for distributing kits")
            data = data.replace(before, after)
    clean = data.lower().replace(b"\0",b"").replace(b"\\",b"/")
    if b":/users/" in clean or b"/.local/q/" in clean:
        raise ValueError("Review remaining host path: "+name)
    return data


def qt_kit(z, profile, base):
    arch, graphics, linkage = profile.split("-")
    build = (base/PROFILES[profile]).resolve()
    kit = build/"kit"
    meta = json.loads((kit/"qt-build.json").read_text(encoding="utf-8-sig"))
    if (meta["version"] != VERSION or meta["edition"] != "OpenSource" or meta["arch"] != arch or
        meta.get("graphics","Desktop").lower() != graphics or meta.get("linkage","Shared").lower() != linkage or
        not meta["compiler"].startswith("14.4") or any(meta["sha256"][x] != QT[x] for x in QT)):
        raise ValueError("Kit metadata mismatch: "+profile)
    meta.pop("prefix",None)
    series = json.loads((SECURITY/"series.json").read_bytes())
    expected = dict(revision=REVISION,series=digest((SECURITY/"series.json").read_bytes()),
                    patch=digest((SECURITY/"qtbase.patch").read_bytes()),
                    applied=[v["id"] for v in series["applied"]])
    if (meta.get("security") != expected or meta.get("tls") != "schannel"
            or "-schannel" not in meta["options"] or series["patch"] != expected["patch"]):
        raise ValueError("Security or Schannel metadata mismatch: "+profile)
    for file in series["files"]:
        pinned(build/"qtbase"/file["path"], file["after"])
    features=(kit/"include/QtNetwork/qtnetwork-config.h").read_text(encoding="utf-8").splitlines()
    if not all("#define QT_FEATURE_"+name+" 1" in features for name in ("ssl","schannel")):
        raise ValueError("Qt Network TLS disabled: "+profile)
    meta.update(linkage=linkage.capitalize(), graphics=graphics.capitalize())
    if graphics == "software":
        for file, sha in meta["patch"].items():
            pinned(build/"qtbase/src/gui/rhi"/file,sha.lower())
        for file, sha in meta["windowsPatch"].items():
            pinned(build/"qtbase/src/plugins/platforms/windows"/file,sha.lower())
    required = ["bin/qmake.exe","bin/moc.exe","bin/rcc.exe","bin/uic.exe","lib/Qt5Widgets.lib","lib/Qt5Core.lib"]
    required += (["bin/Qt5Core.dll","bin/windeployqt.exe","plugins/platforms/qwindows.dll"] if linkage=="shared"
                 else ["plugins/platforms/qwindows.lib","plugins/sqldrivers/qsqlite.lib"])
    for name in required:
        if not (kit/name).is_file():
            raise ValueError("Incomplete kit: "+name)
    for file in sorted(kit.rglob("*")):
        if file.is_symlink():
            raise ValueError("Unexpected link")
        if not file.is_file():
            continue
        name = file.relative_to(kit).as_posix()
        if name in ("qt-build.json","bin/qt.conf"):
            continue
        if file.suffix.lower() in (".pdb",".obj",".ilk",".log") or (file.suffix.lower()==".bat" and not name.startswith("mkspecs/")):
            raise ValueError("Unexpected file: "+name)
        data = relocate(name,file.read_bytes(),build)
        write_member(z,name,data)
    write_member(z,"qt-build.json",(json.dumps(meta,indent=2,sort_keys=True)+"\n").encode())
    write_member(z,"bin/qt.conf",b"[Paths]\r\nPrefix=..\r\nHostPrefix=..\r\n")
    for folder in ["qtbase","qttools"]:
        for file in sorted((build/folder).glob("LICENSE*")):
            if file.is_file():
                write_member(z,"licenses/"+folder+"/"+file.name,file.read_bytes())


def build_sdk(base, cache, sdk, profiles, update=False):
    sdk.mkdir(parents=True,exist_ok=True)
    (sdk/"packages").mkdir(exist_ok=True)
    (sdk/"sources").mkdir(exist_ok=True)
    index = {"version":VERSION,"edition":"OpenSource","toolset":"v143","revision":REVISION,"tls":"schannel","files":{}}
    manifest = sdk/"manifest.json"
    if manifest.exists():
        previous=json.loads(manifest.read_text(encoding="utf-8"))
        if previous["version"]!=VERSION:
            raise ValueError("Use a separate SDK folder")
        if previous.get("revision") != REVISION:
            if not update or set(profiles)!=set(PROFILES):
                raise ValueError("A security revision requires rebuilding the whole matrix")
            index["files"].update({k:v for k,v in previous["files"].items() if k not in PROFILES})
        else:
            index["files"].update(previous["files"])
    def remember(key, path):
        if path.stat().st_size >= 100 * 1024 ** 2:
            raise ValueError("Review oversized file "+path.name)
        index["files"][key]=dict(path=path.relative_to(sdk).as_posix(),sha256=digest(path.read_bytes()),bytes=path.stat().st_size)
        print(key, path.stat().st_size, flush=True)
    (sdk/"security").mkdir(exist_ok=True)
    for key,name in (("series","series.json"),("security","qtbase.patch")):
        target=sdk/"security"/name
        target.write_bytes((SECURITY/name).read_bytes())
        remember(key,target)
    for key,sha in QT.items():
        target=sdk/"sources"/f"{key}-everywhere-opensource-src-{VERSION}.tar.xz"
        if not target.exists():
            target.write_bytes(pinned(base/"cache"/target.name,sha))
        pinned(target,sha)
        remember(key,target)
    for key in ["tools",*profiles]:
        path=sdk/"packages"/(key+".zip")
        if not path.exists() or update:
            with tempfile.TemporaryDirectory(dir=sdk) as tmp:
                part=Path(tmp)/path.name
                with ZipFile(part,"x") as z:
                    if key=="tools":
                        host_tools(z,cache)
                    else:
                        qt_kit(z,key,base)
                with ZipFile(part) as z:
                    if z.testzip() is not None:
                        raise ValueError("Corrupt package "+key)
                os.replace(part,path)
        elif key not in index["files"] or digest(path.read_bytes())!=index["files"][key]["sha256"]:
            raise ValueError(f"Changed archive {key}. Inspect before using --update.")
        remember(key,path)
        manifest.write_text(json.dumps(index,indent=2,sort_keys=True)+"\n",encoding="utf-8")


if __name__=="__main__":
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--base",type=Path,default=ROOT/".local/q")
    cli.add_argument("--cache",type=Path,default=ROOT/".local/sdk-deps")
    cli.add_argument("--sdk",type=Path,default=ROOT/"sdk")
    cli.add_argument("--profile",choices=PROFILES,action="append")
    cli.add_argument("--update",action="store_true",help="Rebuild only the specified packages and tools")
    args=cli.parse_args()
    build_sdk(args.base, args.cache,args.sdk,args.profile or list(PROFILES),args.update)
