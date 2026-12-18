"""Variant 1. Register machine with a textual assembler."""
import re
from xml.etree import ElementTree as ET
from isa import instruction
from codec import Layout

SPEC = {"ldi": (26, 2), "read": (46, 2), "store": (49, 3), "abs": (59, 2)}
SYNTAX = {"ldi": "ri", "read": "rr", "store": "irr", "abs": "rr"}


def parse(source):
    for line, raw in enumerate(source.splitlines(), 1):
        text = raw.partition(";")[0].strip().lower()
        if not text:
            continue
        try:
            name, rest = text.split(None, 1)
            parts = [arg.strip() for arg in rest.split(",")]
            if name not in SYNTAX or len(parts) != len(SYNTAX[name]):
                raise ValueError("expected mnemonic and comma-separated operands")
            values = []
            for part, kind in zip(parts, SYNTAX[name]):
                if kind == "r":
                    if not re.fullmatch(r"r[0-9]+", part) or int(part[1:]) > 127:
                        raise ValueError("expected register r0..r127")
                    values.append(int(part[1:]))
                else:
                    values.append(int(part, 0))
            yield instruction(SPEC, name, values)
        except ValueError as exc:
            raise ValueError(f"line {line}: {exc}") from exc


OP_MASK = 0x3f
LAYOUT = {
    "ldi": Layout(6, (6, 7, 27), signed=2),
    "read": Layout(6, (6, 7, 7)),
    "store": Layout(6, (6, 15, 7, 7)),
    "abs": Layout(6, (6, 7, 7)),
}


class CPU:
    def __init__(self):
        self.r = [0]*128

    def step(self, op, mem):
        b, c, *rest = op.values
        if op.name == "ldi":
            self.r[b] = c
        elif op.name == "read":
            self.r[b] = mem[self.r[c]]
        elif op.name == "store":
            mem[b+self.r[c]] = self.r[rest[0]]
        elif op.name == "abs":
            mem[self.r[b]] = abs(self.r[c])
        else:
            raise ValueError(op.name)


def serialize(rows):
    root = ET.Element("memory")
    for addr, value in rows:
        ET.SubElement(root, "cell", address=str(addr), value=str(value))
    ET.indent(root)
    return ET.tostring(root, encoding="unicode") + "\n"
