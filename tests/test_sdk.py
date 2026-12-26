import hashlib
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'skills/cpp-qt-windows-deployment/scripts'))
import audit

class OfflineSDK(unittest.TestCase):
    def test_lightweight_lock(self):
        dev=ROOT/'skills/cpp-qt-windows-development'
        lock=(dev/'assets/dependencies.json').read_bytes()
        data=json.loads(lock)
        self.assertEqual((data['version'],data['edition'],data['toolset']),('5.15.19','OpenSource','v143'))
        self.assertEqual(data['revision'],'2026.12-r1')
        kits={f'{a}-{g}-{l}' for a in ['x64','x86'] for g in ['desktop','software'] for l in ['shared','static']}
        self.assertEqual(set(data['files']),kits|{'qtbase','qttools','cmake','ninja','linguist','patch','notices','series','security'})
        self.assertIn(hashlib.sha256(lock).hexdigest(),(dev/'scripts/Install-Dependencies.ps1').read_text(encoding='utf8'))
        for key,version in {'cmake':'3.31.10','ninja':'1.13.2','linguist':'5.15.19'}.items():
            self.assertEqual(data['files'][key]['version'],version)
        for key,info in data['files'].items():
            self.assertRegex(info['sha256'],r'^[0-9a-f]{64}$')
            self.assertGreater(info['bytes'],0)
            self.assertRegex(info['path'],r'^[a-zA-Z0-9./-]+$')
            self.assertNotIn('..',info['path'])
            if key in kits|{'cmake','ninja'}:
                self.assertEqual(info['path'],f'packages/{key}.zip')
        for file in (ROOT/'skills').rglob('*'):
            self.assertNotIn(file.suffix.lower(),{'.exe','.zip','.dll','.lib','.xz','.7z'})
        if (ROOT/'.git').exists():
            tracked=subprocess.check_output(['git','ls-files','--','sdk'],cwd=ROOT).decode().splitlines()
            self.assertFalse(any(x.endswith(('.zip','.xz','.exe','.dll')) or x.startswith('sdk/ms/') for x in tracked))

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
