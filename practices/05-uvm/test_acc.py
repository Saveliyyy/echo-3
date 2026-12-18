from pathlib import Path
import unittest
from isa import parse
import acc

HERE = Path(__file__).parent / "examples" / "acc"


class Accumulator(unittest.TestCase):
    def setUp(self):
        self.code = parse(acc, (HERE/"spec.csv").read_text())

    def test_ir(self):
        self.assertEqual([tuple(op.fields().values()) for op in self.code],
                         [(143,635), (227,517), (251,32), (48,739)])
        for bad in ["add,5", "ldi", "read,12,34", "store,x", 'sgn,"broken']:
            with self.assertRaises(ValueError):
                parse(acc, bad)
