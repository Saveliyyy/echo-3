"""Variant 3. CSV assembly for a single accumulator."""
import csv
import io
import json
from isa import instruction
from codec import Layout

SPEC = {"ldi": (143, 1), "read": (227, 1), "store": (251, 1), "sgn": (48, 1)}


def parse(source):
    reader = csv.reader(io.StringIO(source), skipinitialspace=True, strict=True)
    try:
        for record in reader:
            if not record:
                continue
            if len(record) != 2:
                raise ValueError("two CSV fields required")
            name, number = (item.strip() for item in record)
            yield instruction(SPEC, name.lower(), [int(number, 10)])
    except (csv.Error, ValueError) as exc:
        raise ValueError(f"CSV line {reader.line_num}: {exc}") from exc


OP_MASK = 0xff
LAYOUT = {
    "ldi": Layout(5, (8, 31), signed=1),
    "read": Layout(3, (8, 11)),
    "store": Layout(5, (8, 31)),
    "sgn": Layout(5, (8, 31)),
}


class CPU:
    def __init__(self):
        self.acc = 0

    def step(self, op, mem):
        b, = op.values
        if op.name == "ldi":
            self.acc = b
        elif op.name == "read":
            self.acc = mem[self.acc+b]
        elif op.name == "store":
            mem[b] = self.acc
        elif op.name == "sgn":
            value = mem[b]
            self.acc = (value > 0) - (value < 0)
        else:
            raise ValueError(op.name)


def serialize(rows):
    return json.dumps([{"address": a, "value": v} for a, v in rows], indent=2) + "\n"
