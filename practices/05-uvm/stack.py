"""Variant 2. JSON assembly for the stack architecture."""
import json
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
