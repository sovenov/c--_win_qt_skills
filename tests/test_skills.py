import contextlib
import io
import json
import re
import struct
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import yaml
from PIL import Image

ROOT=Path(__file__).resolve().parents[1]
DEV,UI,DEP=[ROOT/'skills'/('cpp-qt-windows-'+part) for part in ('development','ui-design','deployment')]
for skill in DEV, UI, DEP:
    sys.path.insert(0,str(skill/'scripts'))
import audit
import check_contrast as contrast
import check_imports as pe
import compare_ui
import compare_runs
import frame_times
import notices
import record_cli


class Package(unittest.TestCase):
    def test_discovery(self):
        for d in DEV,UI,DEP:
            first,header,body=(d/'SKILL.md').read_text(encoding='utf-8').split('---',2)
            self.assertEqual(first,'')
            meta=yaml.safe_load(header)
            self.assertEqual(meta['name'],d.name)
            self.assertIn('Qt',meta['description'])
            self.assertLess(len(meta['description']),1025)
            self.assertLess(len(body.splitlines()),100)
            self.assertIn('5.15.19',body)
            self.assertEqual((d/'LICENSE').read_bytes(),(ROOT/'LICENSE').read_bytes())
            config=yaml.safe_load((d/'agents/openai.yaml').read_text(encoding='utf-8'))
            self.assertIn('$'+d.name,config['interface']['default_prompt'])
            self.assertTrue(config.get('policy',{}).get('allow_implicit_invocation',True))

    def test_standalone_links(self):
        for d in DEV,UI,DEP:
            for md in d.rglob('*.md'):
                for link in re.findall(r'\]\(([^)]+)\)',md.read_text(encoding='utf-8')):
                    if link.startswith(('https://','#')):
                        continue
                    path=(md.parent/link.split('#')[0]).resolve()
                    self.assertIn(d,path.parents)
                    self.assertTrue(path.exists(),path)

    def test_synchronized_assets(self):
        for tool in ('sync.py','gallery_data.py'):
            subprocess.run([sys.executable,str(ROOT/'tools'/tool)],check=True)

    def test_profiles(self):
        src=UI/'assets/examples/style-lab'
        data=json.loads((src/'profiles.json').read_text(encoding='utf-8'))
        self.assertEqual(len(set(data['layouts'])),12)
        self.assertEqual(len(set(p['id'] for p in data['profiles'])),16)
        self.assertEqual(len(set(p['appearance'] for p in data['profiles'])),16)
        for p in data['profiles']:
            for mode in ('light','dark'):
                self.assertEqual(set(p[mode]),{'accent','background','surface','text'})
        cards=json.loads((src/'components.json').read_text(encoding='utf-8'))
        cases=re.findall(r'\bcase (\d+):',(src/'components.h').read_text(encoding='utf-8'))
        self.assertEqual(sorted(map(int,cases)),list(range(1,65)))
        self.assertEqual([r['id'] for r in cards],list(range(1,65)))
        self.assertTrue(all(r['stateRu'] and r['checkRu'] and r['qt'] for r in cards))

    def test_contrast(self):
        data=json.loads((UI/'assets/contrast.json').read_text())
        rows=list(contrast.audit(data))
        self.assertEqual(len(rows),96)
        self.assertTrue(all(ratio>=minimum for *_,ratio,minimum in rows))
        self.assertEqual(contrast.contrast('#ffffff','#000000'),21)
        with self.assertRaises(ValueError): contrast.luminance('#fff')

    def test_examples(self):
        names={d.parent.name for s in [DEV,UI] for d in (s/'assets/examples').glob('*/sample.cmake')}
        self.assertEqual(names,set('cpu console tray desktop sqlite acceleration style-lab transfer catalog monitor'.split()))
        for s in [DEV,UI,DEP]:
            root=s/'assets/examples'
            presets=json.loads((root/'CMakePresets.json').read_text())
            self.assertEqual(set(x['name'] for x in presets['configurePresets']),{'Release','Debug','RelWithDebInfo'})
            for source in root.glob('*/main.cpp'):
                text=source.read_text(encoding='utf-8')
                self.assertIn('kitMatches()',text)
                self.assertTrue((source.parent/'sample.cmake').is_file())


class Tools(unittest.TestCase):
    def test_cli(self):
        with tempfile.TemporaryDirectory() as tmp:
            left,right=Path(tmp)/'before',Path(tmp)/'after'
            for folder in [left,right]:
                args=[str(folder),'--',sys.executable,'-c',"import sys; sys.stdout.buffer.write(b'a\\r\\n'); sys.exit(3)"]
                with contextlib.redirect_stdout(io.StringIO()): record_cli.main(args)
            self.assertEqual(compare_runs.compare(left,right)['status'],'equal')
            (right/'stdout.bin').write_bytes(b'a\n')
            self.assertEqual(compare_runs.compare(left,right)['status'],'different')

    def test_pixels(self):
        a=Image.new('RGB',(4,3),'white')
        b=a.copy()
        b.putpixel((2,1),(254,255,255))
        self.assertEqual(compare_ui.difference(a,b)[0]['pixels'],1)
        self.assertEqual(compare_ui.difference(a,b,1)[0]['pixels'],0)
        with self.assertRaises(ValueError): compare_ui.difference(a,b.crop((0,0,1,1)))

    def test_comparison_report(self):
        with tempfile.TemporaryDirectory() as tmp:
            png=UI/'assets/gallery/qt-fluent.png'
            output=Path(tmp)/'compare.html'
            subprocess.run([sys.executable,str(UI/'scripts/compare_ui.py'),str(png),str(png),
                            '--report',str(output)],capture_output=True,check=True)
            self.assertIn('data:image/png',output.read_text(encoding='utf-8'))

    def test_pacing(self):
        r=frame_times.summarize(io.StringIO('interval_ms\n100\n16\n17\n35\n'),60,1)
        self.assertEqual((r['samples'],r['p95_ms'],r['over_budget']),(3,35,2))

    def test_api_schema_and_forwarder(self):
        key='api-ms-win-test-l1-1-0'.encode('utf-16-le')
        host='core.dll'.encode('utf-16-le')
        raw=struct.pack('<7I',6,72+len(key)+len(host),0,1,28,0,0)
        raw+=struct.pack('<6I',0,72,len(key),len(key)-4,52,1)
        raw+=struct.pack('<5I',0,0,0,72+len(key),len(host))+key+host
        schema=pe.parse_schema(raw)
        names={'core.dll':Path('core.dll'),'final.dll':Path('final.dll')}
        cache={names['core.dll']:(1,{'Run':'FINAL.#2'}),names['final.dll']:(1,{2:None})}
        result,trace=pe.resolve(pe.Entry('api-ms-win-test-l1-1-0.dll','Run'),'app.exe',1,names,cache,schema)
        self.assertEqual(result,'matched')
        self.assertEqual(trace[-1]['symbol'],2)
        with self.assertRaises(ValueError): pe.parse_schema(raw[:-1])

    def test_delayed_and_wrong_machine(self):
        self.assertEqual(pe.compare(pe.Entry('a.dll','F',True),1,None),'review-delay')
        self.assertEqual(pe.compare(pe.Entry('a.dll','F'),1,(2,{})),'wrong-machine')
        self.assertEqual(pe.severity('unresolved-dll',True),'error')
        self.assertEqual(pe.severity('unresolved-dll',False),'review')
        self.assertEqual(pe.severity('missing-symbol',True,True),'review')

    def test_stage_checks(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp).resolve(strict=True)
            for name in ['app.exe','Qt5Core.dll','Qt5Gamepad.dll','platforms/qdirect2d.dll','QtQuick.2/qmldir','QtQuick/Controls.2/qmldir']:
                f=root/name
                f.parent.mkdir(exist_ok=True,parents=True)
                f.touch()
            rows=[dict(module=dll,symbol=fn,kind=kind,severity='review',result='unresolved-dll') for dll,fn,kind in [
                ('user32.dll','SetProcessDpiAwarenessContext','direct'),('qt5widgets.dll','Foo','direct'),
                ('kernel32.dll','GetProcAddress','direct')]]
            fake={'images':[dict(path=str(root/'app.exe'),counts={},imports=rows)]}
            with patch.object(audit,'binary_info',return_value=(0x8664,[5,15,19])),patch.object(audit,'analyze',return_value=fake):
                a=audit.audit(root,'x64',gui=True,sqlite=True,qml=['QtQuick.2','QtQuick.Controls.2'])
                self.assertTrue(any('needs build' in x for x in a['errors']))
                self.assertTrue(any('qt5widgets.dll' in x for x in a['errors']))
                self.assertTrue(any('qwindows.dll' in x for x in a['errors']))
                self.assertTrue(any('qsqlite.dll' in x for x in a['errors']))
                self.assertFalse(any('qmldir' in x or 'debug' in x for x in a['errors']))
                self.assertTrue(any('dynamic' in x for x in a['review']))
                rows.clear()
                fake['images'][0]['counts']={'empty':1}
                self.assertEqual(audit.audit(root,'x64',reference=root)['status'],'review')
                for name in ('Qt5Charts.dll','Qt5Cored.dll'):
                    (root/name).touch()
                errors=audit.audit(root,'x86')['errors']
                for label in ['GPL','Wrong architecture','debug']:
                    self.assertTrue(any(label in s for s in errors))

    def test_attribution_outside_thirdparty(self):
        with tempfile.TemporaryDirectory() as tmp:
            base=Path(tmp)
            src=base/'src/corelib/codecs'
            src.mkdir(parents=True)
            (base/'.qmake.conf').write_text('MODULE_VERSION = 5.15.19')
            for f in ('LICENSE.LGPL3','LICENSE.GPL3'): (base/f).write_text('fixture')
            (src/'notice').write_text('keep me')
            (src/'qt_attribution.json').write_text(json.dumps(dict(Id='codec',License='MIT',LicenseFile='notice',Name='Demo')))
            stage=base/'stage'; stage.mkdir()
            (stage/'app.exe').touch()
            out=base/'notices'
            result=notices.draft(stage,base,out,['codec'])
            self.assertEqual(result['status'],'review')
            self.assertEqual((out/'licenses/codec.txt').read_text(),'keep me')
            with self.assertRaises(ValueError): notices.draft(stage,base,base/'other',['missing'])
