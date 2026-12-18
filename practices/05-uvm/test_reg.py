from pathlib import Path
import unittest
from isa import parse
import reg

HERE = Path(__file__).parent / "examples" / "reg"


class Register(unittest.TestCase):
    def setUp(self):
        self.code = parse(reg, (HERE/"spec.asm").read_text())

    def test_ir(self):
        self.assertEqual([tuple(op.fields().values()) for op in self.code],
                         [(26,28,43), (46,9,55), (49,238,60,20), (59,23,65)])
        for bad in ["abs r128, r2", "ldi r2", "read r2, 5", "store 1,r1,r2,r3", ""]:
            with self.assertRaises(ValueError):
                parse(reg, bad)

    def test_bytes(self):
        from codec import assemble, decode
        raw = b"".join(assemble(reg, self.code))
        self.assertEqual(raw, bytes.fromhex("1a6705000000 6ee206000000 b13b80470100 fb2508000000"))
        self.assertEqual([decode(reg, raw, i)[0] for i in range(0, 24, 6)], self.code)
        with self.assertRaises(ValueError):
            assemble(reg, parse(reg, "store 32768, r1, r2"))
