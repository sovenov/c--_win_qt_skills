import csv
import json
from pathlib import Path
import sys
import tempfile
import unittest

sys.path.insert(0,str(Path(__file__).parent/'evaluation'))
import bench


class Evaluation(unittest.TestCase):
    def test_assignments(self):
        self.assertTrue(40<=len(bench.CASES)<=60)
        self.assertEqual(len(set(c['prompt'] for c in bench.CASES)),len(bench.CASES))
        self.assertEqual(len(bench.assignments()),len(bench.CASES)*3)
        self.assertNotEqual(bench.assignments(),bench.assignments(32))

    def test_blind_prompts_and_matched_scores(self):
        with tempfile.TemporaryDirectory() as tmp:
            d=Path(tmp)/'trials'
            bench.prepare(d,1)
            self.assertEqual(bench.report(d),{})
            key=json.loads((d/'key.json').read_text())
            with (d/'review.csv').open(newline='') as f:
                rows=list(csv.DictReader(f))
            for row in rows:
                trial=row['trial']
                case,mode,names=key[trial]
                prompt=(d/trial/'prompt.txt').read_text(encoding='utf-8')
                self.assertEqual(prompt,bench.CASES[case-1]['prompt'])
                self.assertNotIn(bench.CASES[case-1]['rubric'],prompt)
                if case==1 or (case==2 and mode=='one'):
                    row['behavior']='1' if mode=='control' else '2'
                    row['evidence']='fixture'
            with (d/'review.csv').open('w',newline='') as f:
                writer=csv.DictWriter(f,fieldnames=list(rows[0]))
                writer.writeheader()
                writer.writerows(rows)
            self.assertEqual(bench.report(d),{'behavior':dict(paired_tasks=1,control=1,one=2,combined=2)})
