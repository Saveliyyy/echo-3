"""Variant 2. JSON assembly for the stack architecture."""
import json
from isa import instruction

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
