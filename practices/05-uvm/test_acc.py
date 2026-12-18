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

    def test_copy(self):
        from interpreter import execute, dump
        from codec import assemble
        import json
        raw = b"".join(assemble(acc, parse(acc, (HERE/"copy.csv").read_text())))
        memory = execute(acc, raw)
        data = json.loads(dump(acc, memory, 1024, 1034))
        self.assertEqual([c["address"] for c in data], list(range(1024, 1035)))
        self.assertEqual([c["value"] for c in data], [23,-17,5] + [0]*5 + [23,-17,5])

    def test_sign(self):
        from interpreter import execute
        from codec import assemble
        raw = b"".join(assemble(acc, parse(acc, (HERE/"sgn.csv").read_text())))
        self.assertEqual(execute(acc, raw)[740], -1)

    def test_vectors(self):
        from codec import assemble
        from interpreter import execute, dump
        from generate_acc import VECTORS, generate
        for i, vector in enumerate(VECTORS, 1):
            source = (HERE / f"v{i}.csv").read_text()
            self.assertEqual(source, generate(vector))
            raw = b"".join(assemble(acc, parse(acc, source)))
            mem = execute(acc, raw)
            expected = [-1 if n < 0 else 1 if n > 0 else 0 for n in vector]
            self.assertEqual([mem[a] for a in range(1024,1029)], expected)
            self.assertEqual(dump(acc, mem, 1024, 1028), (HERE/f"v{i}.json").read_text())
