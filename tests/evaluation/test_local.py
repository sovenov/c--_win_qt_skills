"""Offline regression checks for the local runner and the published anonymized data."""
from collections import Counter
import csv
from pathlib import Path
from statistics import mean
import tempfile
import unittest

import bench
from local_results import MODES, paired
from local_review import blind_input, observation
from local_server import read, save
from local_trials import ANSWER, TEXT_METRICS, discover, load_selected


HERE = Path(__file__).parent


class LocalComparison(unittest.TestCase):
    def test_control_cannot_request_files(self):
        with tempfile.TemporaryDirectory() as name:
            directory = Path(name)
            menu, schema = discover(directory)
            self.assertNotIn('cpp-qt-windows-', menu)
            self.assertEqual(load_selected(directory, {'none': 'skip'}, schema), ANSWER)
            with self.assertRaises(ValueError):
                load_selected(directory, {'none': '../../key.json'}, schema)
            with self.assertRaises(ValueError):
                load_selected(directory, {'unexpected': 'entry'}, schema)

    def test_reviewer_packet_and_missing_checks(self):
        with tempfile.TemporaryDirectory() as name:
            directory = Path(name)
            (directory / 'prompt.txt').write_text(bench.CASES[1]['prompt'], encoding='utf-8')
            save(directory / 'trial.json', dict(route='private', answer=dict(text='cpp-qt-windows-deployment')))
            self.assertIsNone(observation(directory))
            save(directory / 'observed.json', dict(built=False, path='private'))
            packet, _ = blind_input(directory, TEXT_METRICS)
            self.assertNotIn('private', packet)
            self.assertNotIn('cpp-qt-windows-', packet)
            self.assertIn('"built": false', packet)
            save(directory / 'observed.json', dict(built=True, checks={'empty': True}))
            with self.assertRaises(ValueError):
                observation(directory)

    def test_scores_reproduce_the_report(self):
        evidence = read(HERE / 'evidence-0.3.0.json')
        with (HERE / 'scores-0.3.0.csv').open(newline='', encoding='utf-8') as stream:
            data = list(csv.DictReader(stream))
        self.assertEqual(len(data), 144)
        for row in data:
            self.assertEqual(set(row), {'case', 'mode', 'selected', 'capped', *bench.METRICS, *bench.COUNTS})
            self.assertRegex(row['selected'], r'^(?:-|[dpu]{1,3})$')
            row['case'] = int(row['case'])
            row['completion'] = int(row['completion'])
            self.assertEqual(bool(row['routing']), row['mode'] != 'control')
            self.assertFalse(row['behavior'])
        self.assertEqual(paired(data), evidence['completion_pairs'])
        for mode in MODES:
            group = [r for r in data if r['mode'] == mode]
            self.assertEqual(sorted(r['case'] for r in group), list(range(1, 49)))
            stats = evidence['groups'][mode]
            self.assertEqual(stats['capped'], sum(int(r['capped']) for r in group))
            self.assertEqual(stats['completion'], Counter(str(r['completion']) for r in group))
            if mode != 'control':
                self.assertEqual(stats['routing'], Counter(r['routing'] for r in group))
            for metric, result in evidence['means'].items():
                values = [float(r[metric]) for r in group if r[metric] != '']
                self.assertEqual(len(values), result['paired_tasks'])
                self.assertAlmostEqual(mean(values), result[mode])


if __name__ == '__main__':
    unittest.main()
