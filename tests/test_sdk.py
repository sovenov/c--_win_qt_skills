import hashlib
import json
from pathlib import Path
import re
import sys
import tempfile
import unittest
from unittest.mock import patch
from zipfile import ZipFile

ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'skills/cpp-qt-windows-deployment/scripts'))
sys.path.insert(0,str(ROOT/'tools'))
import audit
import package_sdk

class OfflineSDK(unittest.TestCase):
    def test_matrix_and_sources(self):
        sdk=ROOT/'sdk'
        data=json.loads((sdk/'manifest.json').read_text(encoding='utf-8'))
        self.assertEqual((data['version'],data['edition'],data['toolset']),('5.15.19','OpenSource','v143'))
        self.assertEqual(data['revision'],package_sdk.REVISION)
        self.assertEqual(set(data['files']),set(package_sdk.PROFILES)|{'qtbase','qttools','tools','patch','notices','series','security'})
        for key,info in data['files'].items():
            path=(sdk/info['path']).resolve(strict=True)
            with self.subTest(archive=key):
                self.assertTrue(path.is_relative_to(sdk))
                self.assertEqual(info['bytes'],path.stat().st_size)
                self.assertLess(info['bytes'],100*1024**2)
                self.assertEqual(hashlib.sha256(path.read_bytes()).hexdigest(),info['sha256'])
                if key in package_sdk.QT:
                    self.assertEqual(info['sha256'],package_sdk.QT[key])
                if path.suffix!='.zip':
                    continue
                with ZipFile(path) as z:
                    names=z.namelist()
                    self.assertEqual(len(set(n.casefold() for n in names)),len(names))
                    self.assertTrue(all(not n.startswith('/') and ':' not in n and '\\' not in n and
                                        '..' not in n.split('/') for n in names))
                    if key=='notices':
                        self.assertIn('licenses/Apache-Tika-NOTICE.txt',names)
                        continue
                    if key=='tools':
                        self.assertIn('ninja/ninja.exe',names)
                        self.assertIn('cmake/bin/cmake.exe',names)
                        self.assertIn('cmake/bin/ctest.exe',names)
                        self.assertIn('cmake/doc/cmake/Copyright.txt',names)
                        continue
                    arch,graphics,linkage=key.split('-')
                    meta=json.loads(z.read('qt-build.json'))
                    self.assertEqual(meta['security']['series'],data['files']['series']['sha256'])
                    self.assertEqual(meta['security']['patch'],data['files']['security']['sha256'])
                    self.assertEqual(meta['security']['revision'],data['revision'])
                    self.assertEqual(meta['tls'],'schannel')
                    cfg=z.read('include/QtNetwork/qtnetwork-config.h').splitlines()
                    for feature in (b'schannel',b'ssl'):
                        self.assertIn(b'#define QT_FEATURE_'+feature+b' 1',cfg)
                    self.assertEqual(meta['version'],'5.15.19')
                    self.assertEqual(meta['edition'],'OpenSource')
                    self.assertEqual(meta['arch'],arch)
                    self.assertEqual(meta['graphics'].lower(),graphics)
                    self.assertEqual(meta['linkage'].lower(),linkage)
                    self.assertNotIn('prefix',meta)
                    self.assertIn(b'Prefix=..',z.read('bin/qt.conf'))
                    self.assertIn('licenses/qtbase/LICENSE.LGPL3',names)
                    self.assertIn('bin/qmake.exe',names)
                    self.assertIn('bin/rcc.exe',names)
                    self.assertEqual('bin/Qt5Core.dll' in names,linkage=='shared')
                    suffix='.lib' if linkage=='static' else '.dll'
                    self.assertIn('plugins/platforms/qwindows'+suffix,names)
                    self.assertIn('plugins/sqldrivers/qsqlite'+suffix,names)
                    if graphics=='software':
                        self.assertEqual(len(meta['patch']),2)
                        self.assertEqual(len(meta['windowsPatch']),2)
                        self.assertIn('-no-opengl',meta['options'])
                        self.assertNotIn('plugins/platforms/qdirect2d'+suffix,names)
                    self.assertFalse(any(re.search(r'(^|/)(?:vcruntime|msvcp)\d.*\.dll$',s,re.I) for s in names))

    def test_software_profile_detects_gpu_imports(self):
        with tempfile.TemporaryDirectory() as folder:
            # Windows runners may expose TEMP as RUNNER~1. Match audit()'s canonical paths.
            root=Path(folder).resolve(strict=True)
            exe=root/'app.exe'
            exe.touch()
            rows=[dict(module=lib,symbol='Entry',kind=kind,result='available') for lib,kind in
                  [('d3d11.dll','direct'),('dxgi.dll','delay'),('opengl32.dll','direct'),
                   ('libGLESv2.dll','delay'),('vcruntime140.dll','direct'),('qt5widgets.dll','delay')]]
            report={'images':[dict(path=str(exe),counts={},imports=rows)]}
            with patch.object(audit,'binary_info',return_value=(0x8664,None)),patch.object(audit,'analyze',return_value=report):
                a=audit.audit(root,'x64',single_exe=True,software=True)
                self.assertEqual(a['status'],'error')
                for row in rows:
                    self.assertTrue(any(row['module'] in x and row['kind'] in x for x in a['errors']))
                rows[:] = [dict(module='kernel32.dll',symbol='CloseHandle',kind='direct',result='available')]
                self.assertEqual(audit.audit(root,'x64',single_exe=True,software=True)['errors'],[])
                (root/'other.txt').touch()
                self.assertTrue(audit.audit(root,'x64',single_exe=True)['errors'])

    def test_invalid_source_hash_rejected(self):
        with tempfile.TemporaryDirectory() as folder:
            p=Path(folder)/'kit.zip'
            p.write_bytes(b'corrupt')
            with self.assertRaises(ValueError):
                package_sdk.pinned(p,'0'*64)
