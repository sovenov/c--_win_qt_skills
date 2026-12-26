"""Build offline blind assignments or aggregate separate reviewer scores. No API calls."""
import argparse
import csv
import json
import random
from collections import defaultdict
from pathlib import Path
from statistics import mean

CASES=json.loads(Path(__file__).with_name('cases.json').read_text(encoding='utf-8'))
NAMES={'d':'development','p':'deployment','u':'ui-design'}
METRICS=['build','behavior','compatibility','performance','architecture','interface','completion','routing']
COUNTS=['defects','input_tokens','output_tokens','seconds']


def assignments(seed=14393):
    schedule=[]
    for case in CASES:
        route=case['route'].replace('-','')
        for mode,skills in [('control',''),('one',route[:1] or 'p'),('combined',route if len(route)>1 else 'dup')]:
            schedule.append((case['id'],mode,['cpp-qt-windows-'+NAMES[k] for k in skills]))
    random.Random(seed).shuffle(schedule)
    return {f'T{i:03}':row for i,row in enumerate(schedule,1)}


def prepare(dest,seed):
    dest.mkdir()
    jobs=assignments(seed)
    (dest/'key.json').write_text(json.dumps(jobs,indent=2),encoding='utf-8')
    with (dest/'review.csv').open('x',encoding='utf-8',newline='') as out:
        writer=csv.writer(out)
        writer.writerow(['trial',*METRICS,*COUNTS,'evidence'])
        for trial,(case,_,_) in jobs.items():
            folder=dest/trial
            folder.mkdir()
            (folder/'prompt.txt').write_text(CASES[case-1]['prompt'],encoding='utf-8')
            writer.writerow([trial]+['']*(len(METRICS)+len(COUNTS)+1))
    return len(jobs)


def report(dest):
    key=json.loads((dest/'key.json').read_text(encoding='utf-8'))
    scores=defaultdict(dict)
    seen=set()
    with (dest/'review.csv').open(encoding='utf-8-sig',newline='') as stream:
        for row in csv.DictReader(stream):
            trial=row['trial']
            if trial in seen or trial not in key:
                raise ValueError('Unknown or duplicate trial '+trial)
            seen.add(trial)
            if not any(row[k] for k in METRICS+COUNTS):
                continue
            if not row['evidence'].strip():
                raise ValueError('Missing evidence '+trial)
            case,mode,_=key[trial]
            for k in METRICS+COUNTS:
                if row[k]:
                    value=float(row[k])
                    if not 0<=value<float('inf') or (k in METRICS and value not in (0,1,2)):
                        raise ValueError('Invalid score '+trial+' '+k)
                    scores[k,case][mode]=value
    result={}
    for k in METRICS+COUNTS:
        rows=[r for (name,_),r in scores.items() if name==k and len(r)==3]
        if rows:
            result[k]={'paired_tasks':len(rows),**{m:mean(r[m] for r in rows) for m in ['control','one','combined']}}
    return result


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('mode',choices=['prepare','report'])
    parser.add_argument('directory',type=Path)
    parser.add_argument('--seed',type=int,default=14393)
    a=parser.parse_args()
    try:
        print(json.dumps(prepare(a.directory,a.seed) if a.mode=='prepare' else report(a.directory),indent=2))
    except (KeyError,ValueError,OSError) as exc:
        parser.error(str(exc))
