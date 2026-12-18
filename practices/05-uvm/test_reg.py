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

    def test_copy(self):
        from interpreter import execute, dump
        from codec import assemble
        from xml.etree import ElementTree as ET
        binary = b"".join(assemble(reg, parse(reg, (HERE/"copy.asm").read_text())))
        memory = execute(reg, binary)
        cells = ET.fromstring(dump(reg, memory, 1024, 1034))
        values = {int(c.get("address")): int(c.get("value")) for c in cells}
        self.assertEqual(list(values.values()), [21,34,55] + [0]*5 + [21,34,55])
        self.assertEqual(memory[0], binary[0])

    def test_abs(self):
        from interpreter import execute
        from codec import assemble
        raw = b"".join(assemble(reg, parse(reg, (HERE/"abs.asm").read_text())))
        self.assertEqual(execute(reg, raw)[1032], 43)

    def test_vectors(self):
        from codec import assemble
        from interpreter import execute, dump
        from generate_reg import VECTORS, generate
        for i, vector in enumerate(VECTORS, 1):
            source = (HERE / f"v{i}.asm").read_text()
            self.assertEqual(source, generate(vector))
            raw = b"".join(assemble(reg, parse(reg, source)))
            mem = execute(reg, raw)
            self.assertEqual([mem[a] for a in range(1024,1040)], vector + list(map(abs, vector)))
            self.assertEqual(dump(reg, mem, 1024, 1039), (HERE/f"v{i}.xml").read_text())
