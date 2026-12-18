"""Variant 2. JSON assembly for the stack architecture."""
import json
import csv
import io
from isa import instruction
from codec import Layout

SPEC = {"push": (24, 1), "read": (46, 1), "store": (38, 0), "pow": (61, 2)}


def parse(source):
    rows = json.loads(source)
    if not isinstance(rows, list):
        raise ValueError("expected an array of instructions")
    for number, row in enumerate(rows, 1):
        if not isinstance(row, list) or not row:
            raise ValueError(f"row {number}: expected [mnemonic, ...]")
        try:
            yield instruction(SPEC, row[0], row[1:])
        except ValueError as exc:
            raise ValueError(f"row {number}: {exc}") from exc


OP_MASK = 0x3f
LAYOUT = {
    "push": Layout(2, (6, 8)),
    "read": Layout(5, (6, 31)),
    "store": Layout(1, (6,)),
    "pow": Layout(4, (6, 11, 11)),
}


class CPU:
    def __init__(self):
        self.stack = []

    def step(self, op, mem):
        s = self.stack
        if op.name == "push":
            s.append(op.values[0])
        elif op.name == "read":
            s.append(mem[op.values[0]])
        elif op.name == "store":
            if len(s) < 2:
                raise ValueError("store requires address and value")
            value = s.pop()
            mem[s.pop()] = value
        else:
            raise ValueError(op.name)


def serialize(rows):
    out = io.StringIO()
    writer = csv.writer(out, lineterminator="\n")
    writer.writerow(["address", "value"])
    writer.writerows(rows)
    return out.getvalue()
