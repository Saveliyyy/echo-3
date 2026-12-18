from pathlib import Path
import unittest
from isa import parse
import stack

HERE = Path(__file__).parent / "examples" / "stack"


class Stack(unittest.TestCase):
    def setUp(self):
        self.code = parse(stack, (HERE/"spec.json").read_text())

    def test_ir(self):
        self.assertEqual([tuple(op.fields().values()) for op in self.code],
                         [(24,38), (46,309), (38,), (61,180,1)])
        for bad in ['[["push",true]]', '[["pow",1]]', '{}', '[1]', '[["store",0]]']:
            with self.assertRaises(ValueError):
                parse(stack, bad)

    def test_bytes(self):
        from codec import assemble, decode
        raw = b"".join(assemble(stack, self.code))
        self.assertEqual(raw, bytes.fromhex("9809 6e4d000000 26 3d2d0200"))
        self.assertEqual([decode(stack, raw, i)[0] for i in [0,2,7,8]], self.code)
        for bad in ['[["push",256]]', '[["pow",1,2048]]', '[["read",-1]]']:
            with self.assertRaises(ValueError):
                assemble(stack, parse(stack, bad))

    def test_copy(self):
        from interpreter import execute, dump
        from codec import assemble
        binary = b"".join(assemble(stack, parse(stack, (HERE/"copy.json").read_text())))
        memory = execute(stack, binary)
        self.assertEqual(dump(stack, memory, 200, 202), "address,value\n200,11\n201,22\n202,33\n")
        self.assertEqual([memory[i] for i in range(192,195)], [11,22,33])
        with self.assertRaisesRegex(ValueError, "store requires"):
            execute(stack, bytes([38]))

    def test_power(self):
        from interpreter import execute
        from codec import assemble
        raw = b"".join(assemble(stack, parse(stack, (HERE/"pow.json").read_text())))
        self.assertEqual(execute(stack, raw)[200], 81)
        with self.assertRaisesRegex(ValueError, "pow requires"):
            execute(stack, bytes.fromhex("3d2d0200"))
