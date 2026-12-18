from pathlib import Path
import random
import tempfile
import unittest
import machines as m
import one


class Machines(unittest.TestCase):
    def setUp(self):
        self.table, self.ir = one.first_pass(Path("sum.asm").read_text(encoding="utf-8"))
        self.code = one.encode(one.second_pass(self.table, self.ir))

    def test_examples(self):
        self.assertEqual(self.table, {"loop": 2, "done": 7, "zero": 10, "sum": 11})
        self.assertEqual(self.ir[3], ("jz", "done"))
        self.assertEqual(self.code, [3010,4011,1000,8007,5011,4011,9002,3011,2000,10000,0,0])

    def test_equivalent(self):
        rng = random.Random(102)
        vectors = [list(range(1,10)), [], [-1, 2, 0, 17]]
        vectors.extend([rng.randint(-90, 90) for _ in range(25)] for _ in range(100))
        for seq in vectors:
            seq = seq + [0]
            for vm, code in ((one.execute, self.code), (m.stack_vm, m.program("stack")),
                             (m.reg_vm, m.program("reg"))):
                out = []
                vm(code, iter(seq).__next__, out.append)
                self.assertEqual(out, [sum(seq[:seq.index(0)])])

    def test_discriminant(self):
        for a,b,c in [(1,-5,6), (1,0,2), (-2,3,7), (0,0,0)]:
            for vm, target in [(m.stack_vm,"stack"), (m.reg_vm,"reg")]:
                out = []
                vm(m.program(target, (a,b,c)), None, out.append)
                self.assertEqual(out, [b*b-4*a*c])

    def test_binary(self):
        with tempfile.TemporaryDirectory() as d:
            path = Path(d) / "prog.bin"
            for code in (m.program("stack"), m.program("stack", (1,-5,6))):
                m.save(path, code)
                self.assertEqual(m.load(path), code)
            for raw in [b"bad", m.MAGIC+b"\x00\x01", m.MAGIC+b"\xff"]:
                path.write_bytes(raw)
                with self.assertRaises(ValueError):
                    m.load(path)

    def test_traps(self):
        with self.assertRaises(ValueError):
            one.second_pass({}, [("ld", "unknown")])
        with self.assertRaises(ValueError):
            one.first_pass("a get\na put")
        with self.assertRaises(ValueError):
            m.stack_vm([("sub",)], None, None)
        with self.assertRaises(ValueError):
            m.reg_vm([("get", -1)], None, None)
        with self.assertRaises(RuntimeError):
            one.execute([9000], None, None, limit=3)


if __name__ == "__main__":
    unittest.main()
