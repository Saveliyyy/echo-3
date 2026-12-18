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

    def test_bytes(self):
        from codec import assemble, decode
        raw = b"".join(assemble(acc, self.code))
        self.assertEqual(raw, bytes.fromhex("8f7b020000 e30502 fb20000000 30e3020000"))
        self.assertEqual([decode(acc, raw, i)[0] for i in [0,5,8,13]], self.code)
        for bad in ["store,-1", "read,2048", "ldi,-1073741825"]:
            with self.assertRaises(ValueError):
                assemble(acc, parse(acc, bad))
