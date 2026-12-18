"""Variant 1. Register machine with a textual assembler."""
import re
from isa import instruction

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
