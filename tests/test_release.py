"""Offline checks for the SDK's source changes, test paths and project boundaries."""
from pathlib import Path
import hashlib
import json
import os
import subprocess
import sys
import tarfile
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
DEV = ROOT/'skills/cpp-qt-windows-development'
UI = ROOT/'skills/cpp-qt-windows-ui-design'


class Release(unittest.TestCase):
    def test_security_series(self):
        assets = DEV/'assets/security'
        series = json.loads((assets/'series.json').read_bytes())
        self.assertEqual(series['qt'],'5.15.19')
        self.assertEqual(len(series['applied']),len({fix['id'] for fix in series['applied']}))
        self.assertEqual({p for fix in series['applied'] for p in fix['paths']},
                         {x['path'] for x in series['files']})
        self.assertEqual(hashlib.sha256((assets/'qtbase.patch').read_bytes()).hexdigest(),series['patch'])
        self.assertIn(hashlib.sha256((assets/'series.json').read_bytes()).hexdigest(),
                      (DEV/'scripts/Security.ps1').read_text(encoding='utf8'))
        for name in ('series.json','qtbase.patch'):
            self.assertEqual((assets/name).read_bytes(), (ROOT/'sdk/security'/name).read_bytes())
        ledger=json.loads((ROOT/'sdk/security/advisories.json').read_bytes())
        self.assertEqual(ledger['series_sha256'],hashlib.sha256((assets/'series.json').read_bytes()).hexdigest())
        self.assertEqual(ledger['applied'],[item['id'] for item in series['applied']])
        ids=ledger['already_in_base']+ledger['applied']+list(ledger['excluded'])
        self.assertEqual(len(ids),len(set(ids)))

    @unittest.skipUnless(sys.platform=='win32','Windows PowerShell patch helper')
    def test_apply_and_verify_security_series(self):
        assets=DEV/'assets/security'
        series=json.loads((assets/'series.json').read_bytes())
        expected={item['path']:item for item in series['files']}
        env={k:v for k,v in os.environ.items() if k.upper()!='PSMODULEPATH'}
        with tempfile.TemporaryDirectory() as temp:
            folder=Path(temp)
            env['TEST_QT_SOURCE']=temp
            with tarfile.open(ROOT/'sdk/sources/qtbase-everywhere-opensource-src-5.15.19.tar.xz','r|xz') as src:
                for member in src:
                    name=member.name.partition('/')[2]
                    if name in expected:
                        self.assertTrue(member.isfile())
                        path=folder/name
                        self.assertTrue(path.resolve().is_relative_to(folder.resolve()))
                        path.parent.mkdir(parents=True,exist_ok=True)
                        path.write_bytes(src.extractfile(member).read())
            def check(field):
                for name,entry in expected.items():
                    self.assertEqual(hashlib.sha256((folder/name).read_bytes()).hexdigest(),entry[field])
            def apply(verify=False):
                code=("$ErrorActionPreference='Stop'; . ./scripts/Security.ps1; "
                      "$null=Set-QtSecuritySeries $env:TEST_QT_SOURCE"+(' -VerifyOnly' if verify else ''))
                return subprocess.run(['powershell.exe','-NoProfile','-ExecutionPolicy','RemoteSigned','-Command',code],
                                      cwd=DEV,env=env,stdout=subprocess.PIPE,stderr=subprocess.STDOUT)
            check('before')
            path=folder/series['files'][-1]['path']
            original=path.read_bytes()
            path.write_bytes(original+b'changed')
            self.assertIn(b'Unexpected original source',apply().stdout)
            path.write_bytes(original)
            check('before')
            result=apply()
            self.assertEqual(result.returncode,0,result.stdout)
            check('after')
            self.assertEqual(apply(True).returncode,0)
            path.write_bytes(original)
            self.assertIn(b'Changed security source',apply(True).stdout)

    def test_starter_boundaries(self):
        for folder in ('desktop','console'):
            starter=DEV/'assets/templates'/folder
            main=(starter/'src/main.cpp').read_text(encoding='utf8')
            self.assertNotIn('--smoke',main)
            self.assertIn('kitMatches()',main)
            self.assertIn('add_test(', (starter/'CMakeLists.txt').read_text(encoding='utf8'))
        all_gui=[p for skill in (DEV,UI) for p in (skill/'assets').rglob('main.cpp')
                 if 'QApplication app(' in p.read_text(encoding='utf8')]
        self.assertGreaterEqual(len(all_gui),7)
        for p in all_gui:
            code=p.read_text(encoding='utf8')
            self.assertLess(code.index('configureQtDpi();'),code.index('QApplication app('))

    @unittest.skipUnless(sys.platform=='win32','Windows 8.3 alias')
    def test_runner_temp_alias(self):
        import ctypes
        with tempfile.TemporaryDirectory(prefix='runner account ') as temp:
            short=ctypes.create_unicode_buffer(32768)
            n=ctypes.windll.kernel32.GetShortPathNameW(temp,short,len(short))
            if not n or n>=len(short) or Path(short.value)==Path(temp).resolve():
                self.skipTest('8.3 names disabled on the test volume')
            env=dict(os.environ,TEMP=short.value,TMP=short.value,TMPDIR=short.value)
            subprocess.run([sys.executable,'-B','-m','unittest',
                            'test_sdk.OfflineSDK.test_software_profile_detects_gpu_imports',
                            'test_skills.Tools.test_stage_checks'],env=env,cwd=ROOT/'tests',check=True)

    def test_no_public_compiler(self):
        manifest=json.loads((ROOT/'sdk/manifest.json').read_bytes())
        self.assertTrue(all(not v['path'].startswith('ms/') for v in manifest['files'].values()))
        if (ROOT/'.git').exists():
            self.assertEqual(subprocess.check_output(['git','ls-files','--','sdk/ms'],cwd=ROOT),b'')
