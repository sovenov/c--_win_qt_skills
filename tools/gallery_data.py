"""Export shared Qt resources for file:// and a searchable recipe index."""
import json
import sys
from pathlib import Path

ui = Path(__file__).resolve().parents[1]/'skills/cpp-qt-windows-ui-design'
source = ui/'assets/examples/style-lab'
data = json.loads((source/'profiles.json').read_text(encoding='utf-8'))
rows = json.loads((source/'components.json').read_text(encoding='utf-8'))
data['components'] = rows
palette = {'themes':{}, 'pairs':[['text','surface',4.5],['text','background',4.5],['accent','surface',4.5]]}
for p in data['profiles']:
    for mode in ('light','dark'):
        palette['themes'][p['id']+'-'+mode] = p[mode]
table = ['# Component recipes', '', 'Select the numbered case in the [working factory](../assets/examples/style-lab/components.h). All controls have an accessible name. Check Tab reachability, focus visibility, disabled presentation and long labels in addition to each row. The lab uses disposable demo data.', '', '|Case|Control|Implementation|States and behavior|Keyboard, access and acceptance|','|---|---|---|---|---|']
table += ['|{id}|{name}|{qt}|{state}|{check}|'.format(**r) for r in rows]
for path, content in {
    'assets/gallery/data.js':'window.LAB = '+json.dumps(data,ensure_ascii=False,indent=1)+';',
    'assets/contrast.json':json.dumps(palette,indent=2),
    'references/components.md':'\n'.join(table)
}.items():
    f=ui/path
    if '--write' in sys.argv:
        f.parent.mkdir(parents=True,exist_ok=True)
        f.write_text(content+'\n',encoding='utf-8')
    elif f.read_text(encoding='utf-8') != content+'\n':
        raise SystemExit('Generated file differs: '+path)

entry=(ui/'assets/gallery/index.html').read_text(encoding='utf-8')
prefix='skills/cpp-qt-windows-ui-design/assets/gallery/'
for f in ['gallery.css','data.js','gallery.js']:
    entry=entry.replace('"'+f+'"','"'+prefix+f+'"')
root=ui.parents[1]/'index.html'
if '--write' in sys.argv:
    root.write_text(entry,encoding='utf-8')
elif root.read_text(encoding='utf-8')!=entry:
    raise SystemExit('Root gallery is out of sync')
