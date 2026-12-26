import sys
import unittest
from pathlib import Path

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'skills/cpp-qt-windows-deployment/scripts'))
from verify_guest import compare


class Guest(unittest.TestCase):
    def setUp(self):
        self.program = dict(Program='desktop.exe',SHA256='ab'*32,Exit=0,DurationMs=12)
        self.manifest = dict(Programs=['desktop.exe'], Files=[dict(Name='desktop.exe',SHA256='AB'*32)])
        self.report = dict(Build='14393',Arch='x64',Error=None,Checks=[self.program],Folder='private')

    def test_match(self):
        report=compare(self.manifest,self.program,self.report,14393)
        self.assertEqual(report['smoke'][0]['guest_ms'],12)
        self.assertNotIn('private',str(report))

    def test_reject_incomplete_or_mismatched_results(self):
        for update in (dict(Build=26100),dict(Error='failed'),dict(Checks=[]),dict(Checks=[self.program]*2),
                       dict(Checks=[dict(self.program,Exit=7)]),dict(Checks=[dict(self.program,SHA256='bc'*32)])):
            with self.subTest(update=update), self.assertRaises(ValueError):
                compare(self.manifest,self.program,dict(self.report,**update),14393)
