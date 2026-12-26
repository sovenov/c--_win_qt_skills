"""Offline Chromium regression, with optional installed Windows Style Lab."""
import argparse
import json
from pathlib import Path
import os
import subprocess
import tempfile

from playwright.sync_api import sync_playwright, expect

ROOT = Path(__file__).resolve().parents[1]
UI = ROOT / 'skills/cpp-qt-windows-ui-design/assets/gallery'


def run(native=None):
    with sync_playwright() as pw, tempfile.TemporaryDirectory() as tmp:
        tmp = Path(tmp)
        browser = pw.chromium.launch(executable_path=os.getenv('PLAYWRIGHT_CHROMIUM'))
        page = browser.new_page(offline=True, viewport={'width':1440,'height':910})
        errors = []
        page.on('pageerror',lambda e:errors.append(str(e)))
        page.on('request',lambda r:errors.append(r.url) if r.url.startswith(('http:','https:')) else None)
        for doc in [UI/'index.html',ROOT/'index.html']:
            page.goto(doc.as_uri())
            assert page.locator('#styles button').count()==16
            assert page.locator('#layout option').count()==12
            assert page.locator('#images img').evaluate_all('(list)=>list.every(x=>x.naturalWidth>0)')
        dest=ROOT/'output/playwright'
        dest.mkdir(parents=True, exist_ok=True)
        page.screenshot(path=dest/'gallery.png')
        # Use the same event handlers as interactive input for the matrix.
        counts=page.evaluate("""()=>{
          let cases=0, overflow=[];
          for(const b of document.querySelectorAll('#styles button')){
            b.click();
            for(const mode of ['light','dark']){
              document.getElementById(mode).click();
              for(let i=0;i<12;i++){
                const combo=document.getElementById('layout');
                combo.value=String(i);combo.dispatchEvent(new Event('input',{bubbles:true}));
                const w=document.querySelector('.window');
                if (!w || w.offsetHeight<80 || !w.textContent.includes('Орбита')) throw Error('Empty preview');
                if (w.scrollWidth>w.clientWidth+1) overflow.push([b.dataset.id,mode,i]);
                cases++;
              }
            }
          }
          return {cases,overflow};
        }""")
        assert counts['cases']==384 and not counts['overflow'], counts
        page.click('[data-id="fluent"]')
        page.click('#light')
        page.select_option('#layout','1')
        page.click('[data-act=nav2]')
        page.click('[data-act=pause]')
        assert page.locator('.strip').inner_text()=='Приостановлено'
        page.click('#dark')
        assert page.locator('[data-act=pause]').inner_text()=='Продолжить'
        page.select_option('#layout','6')
        page.click('[data-act=nav1]')
        page.click('[data-act=nav0]')
        assert page.locator('[data-act=build]').count()==1
        page.select_option('#layout','1')
        page.click('#compare')
        assert page.locator('.window').count()==2
        page.select_option('#other','paper')
        page.click('#compare')
        page.click('#dark')
        page.select_option('#font','Tahoma')
        page.locator('#gap').fill('14')
        page.locator('#radius').fill('7')
        page.locator('#density').fill('42')
        page.locator('#accent').fill('#58dbcc')
        with page.expect_download() as download:
            page.click('#export')
        file=tmp/'theme.json'
        download.value.save_as(file)
        exported=json.loads(file.read_text(encoding='utf-8'))
        assert (exported['mode'],exported['accent'],exported['gap'],exported['radius'],exported['density'])==('dark','#58dbcc',14,7,42)
        page.click('[data-id="classic"]')
        page.set_input_files('#upload',file)
        expect(page.locator('#accent')).to_have_value('#58dbcc')
        assert page.input_value('#font')=='Tahoma'
        bad=tmp/'bad.json'
        bad.write_text(json.dumps(dict(exported,radius=-1,font='<html>')),encoding='utf-8')
        page.set_input_files('#upload',bad)
        expect(page.locator('#note')).to_contain_text('Не удалось')
        assert page.input_value('#radius')=='7'
        if native:
            for theme,code in [(file,0),(bad,4)]:
                png=tmp/(theme.stem+'.png')
                r=subprocess.run([str(native),'--theme',str(theme),'--capture',str(png)],timeout=20)
                assert r.returncode==code,r.returncode
                assert png.exists()==(code==0)
        page.click('[data-tab="catalog"]')
        assert page.locator('#cards article').count()==64
        page.fill('#query','QSlider')
        assert page.locator('#cards article').count()==2
        page.click('[data-tab="shots"]')
        assert page.locator('#images img').count()==2
        page.click('[data-tab="editor"]')
        for width in [1280,1024,768,390]:
            page.set_viewport_size({'width':width,'height':870})
            page.screenshot(path=dest/f'gallery-{width}.png',full_page=True)
            assert page.evaluate('document.body.scrollWidth<=innerWidth'),width
        page.locator('#size').fill('22')
        page.locator('#gap').fill('24')
        for width,layout in [(1280,'4'),(375,'6')]:
            page.set_viewport_size({'width':width,'height':860})
            page.select_option('#layout',layout)
            assert page.locator('.window').evaluate('(w)=>w.scrollWidth<=w.clientWidth+1')
            if layout=='4':
                assert page.locator('.entry b').first.evaluate('(b)=>b.clientWidth>100')
            else:
                assert page.locator('pre').evaluate("(p)=>getComputedStyle(p).overflowX==='auto'")
        assert not errors, errors
        browser.close()
        print('384 layouts, 64 entries, comparison, controls, offline images and JSON OK. Native import:',bool(native))


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--native',type=Path)
    run(**vars(parser.parse_args()))
