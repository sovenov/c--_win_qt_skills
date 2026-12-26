"""Generate the SDK notices and a readable record of the automated Qt source patch."""
from difflib import unified_diff
from pathlib import Path
import argparse
import hashlib
import json
import sys
from tempfile import TemporaryDirectory
from zipfile import ZipFile
from package_sdk import ROOT, pinned, write_member

sys.path.insert(0,str(ROOT/"skills/cpp-qt-windows-deployment/scripts"))
from notices import draft

COMPONENTS = """aglfn doubleconversion easing freetype freetype-bdf freetype-pcf freetype-zlib
grayraster harfbuzz-ng iaccessible2 icc-sRGB-color-profile libjpeg libpng md4 md4c md5
opengl-headers pcre2 pcre2-sljit pixman psl qbig5codecs qbkcodec qeucjpcodec qeuckrcodec qjiscodec
qsjiscodec qtsciicodec rfc6234 sha1 sha3_endian sha3_keccak smooth-scaling-algorithm sqlite
tika-mimetypes tinycbor unicode-character-database unicode-cldr webgradients wintab zlib""".split()
TIKA = "4cd09bac8d81bd34decf6b95fb23d42fc9b3d6b653ec4be8ef44674b692c97cd"


def generate(q, tika, sdk):
    original=q/"x64-v143-release/qtbase"
    software=q/"x64-v143-release-sw/qtbase"
    changes=[]
    for f in ["src/gui/rhi/rhi.pri","src/gui/rhi/qrhi.cpp","src/plugins/platforms/windows/windows.pri",
              "src/plugins/platforms/windows/qwindowsopengltester.cpp"]:
        a=(original/f).read_text(encoding='utf-8').splitlines(True)
        b=(software/f).read_text(encoding='utf-8').splitlines(True)
        if a==b:
            raise ValueError("Missing patch "+f)
        changes.extend(unified_diff(a,b,fromfile="a/"+f,tofile="b/"+f,n=3))
    (sdk/"sources/qtbase-5.15.19-software.patch").write_bytes("".join(changes).encode("utf-8"))
    manifest=sdk/"manifest.json"
    with TemporaryDirectory() as folder:
        tmp=Path(folder)/'texts'
        draft(sdk/"packages",original,tmp,COMPONENTS)
        with ZipFile(sdk/"NOTICES.zip","w") as z:
            write_member(z,"THIRD_PARTY_NOTICES.txt",(tmp/"THIRD_PARTY_NOTICES.txt").read_bytes()+
                         b"\nSee licenses/Apache-Tika-NOTICE.txt and the SDK NOTICE.md for additional terms.\n")
            write_member(z,"licenses/Apache-Tika-NOTICE.txt",pinned(tika,TIKA))
            for p in sorted((tmp/"licenses").iterdir()):
                write_member(z,"licenses/"+p.name,p.read_bytes())
            for sub in ["qtbase","qttools"]:
                for p in sorted((original.parent/sub).glob("LICENSE*")):
                    if p.is_file():
                        write_member(z,sub+"/"+p.name,p.read_bytes())
    data=json.loads(manifest.read_text(encoding='utf-8'))
    for key,name in [("notices","NOTICES.zip"),("patch","sources/qtbase-5.15.19-software.patch")]:
        payload=(sdk/name).read_bytes()
        data["files"][key]=dict(path=name,sha256=hashlib.sha256(payload).hexdigest(),bytes=len(payload))
    manifest.write_text(json.dumps(data,sort_keys=True,indent=2)+"\n",encoding='utf-8')


if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--base",type=Path,default=ROOT/".local/q")
    p.add_argument("--tika",type=Path,default=ROOT/".local/sdk-deps/tika-NOTICE.txt")
    p.add_argument("--sdk",type=Path,default=ROOT/"sdk")
    a=p.parse_args()
    generate(a.base,a.tika,a.sdk)
