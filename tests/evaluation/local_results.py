"""Join completed blind reviews to assignments. Export numbers only, never generated answers."""
import argparse
from collections import Counter
import csv
from pathlib import Path

import bench
from local_review import observation
from local_server import read, save


MODES = ('control', 'one', 'combined')
CODES = {'cpp-qt-windows-' + name: code for code, name in bench.NAMES.items()}


def row_for(directory, case, mode, offered):
    result = read(directory / 'trial.json')
    review = read(directory / 'review.json')['text']
    answer, route = result['answer'], result['route']
    selected = {CODES[name] for name, option in route['text'].items() if option != 'skip'}
    candidates = {CODES[name] for name in offered}
    if not selected <= candidates:
        raise ValueError('Guide absent from menu')
    target = set(bench.CASES[case-1]['route']) & candidates
    row = dict(trial=directory.name, case=case, mode=mode,
               selected=''.join(sorted(selected)) or '-', capped=int(answer['finish'] == 'length'),
               evidence=directory.name + '/review.json')
    if candidates:
        row['routing'] = 2 if selected == target else int(bool(selected & target))
    for name in ('compatibility', 'architecture', 'interface', 'completion'):
        if name in review:
            row[name] = int(review[name])
    for name in ('input_tokens', 'output_tokens', 'seconds'):
        row[name] = round(answer[name] + route[name], 4)
    data = observation(directory)
    if data:
        row['build'] = 2 if data['built'] else 0
        if data['built']:
            passed = sum(data['checks'].values())
            row['behavior'] = 2 if passed == 13 else int(passed > 0)
    return row


def write_csv(path, columns, rows):
    with path.open('w', encoding='utf-8', newline='') as stream:
        writer = csv.DictWriter(stream, fieldnames=columns, extrasaction='ignore', lineterminator='\n')
        writer.writeheader()
        writer.writerows(rows)


def paired(rows):
    result = {}
    for treatment, baseline in [('one', 'control'), ('combined', 'control'), ('combined', 'one')]:
        changes = Counter()
        for case in bench.CASES:
            scores = {r['mode']: r['completion'] for r in rows if r['case'] == case['id']}
            diff = scores[treatment] - scores[baseline]
            changes['higher' if diff > 0 else 'lower' if diff < 0 else 'same'] += 1
        result[treatment + '_vs_' + baseline] = dict(changes)
    return result


def aggregate(directory):
    key = read(directory / 'key.json')
    schedule = bench.assignments(read(directory / 'plan.json')['seed'])
    if key != {t: list(job) for t, job in schedule.items()}:
        raise ValueError('Invalid assignments')
    rows = [row_for(directory / trial, *assignment) for trial, assignment in key.items()]
    rows.sort(key=lambda r: (r['case'], MODES.index(r['mode'])))
    columns = ['trial', *bench.METRICS, *bench.COUNTS, 'evidence']
    write_csv(directory / 'review.csv', columns, rows)
    public = ['case', 'mode', 'selected', 'capped', *bench.METRICS, *bench.COUNTS]
    write_csv(directory / 'scores.csv', public, rows)
    report = dict(means=bench.report(directory), completion_pairs=paired(rows), modes={})
    for mode in MODES:
        group = [r for r in rows if r['mode'] == mode]
        stats = dict(capped=sum(r['capped'] for r in group),
                     completion=dict(Counter(r['completion'] for r in group)))
        if mode != 'control':
            stats['routing'] = dict(Counter(r['routing'] for r in group))
            stats['unrelated_activations'] = sum(
                r['selected'] != '-' for r in group if bench.CASES[r['case']-1]['route'] == '-')
        report['modes'][mode] = stats
    save(directory / 'summary.json', report)
    return report


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('directory', type=Path)
    print(aggregate(parser.parse_args().directory))
