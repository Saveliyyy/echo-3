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
