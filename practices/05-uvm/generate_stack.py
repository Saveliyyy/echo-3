"""Compute each original element raised to 153 and store it back in place."""
from pathlib import Path
import json
from codec import assemble
from interpreter import execute, dump
from isa import parse
import stack

VECTORS = [[0, 1, 2, 3, 4, 5, 6, 7],
           [9, 8, 7, 6, 5, 4, 3, 2],
           [255, 0, 10, 20, 15, 2, 1, 42]]


def generate(v):
    code = [["push", 240], ["push", 153], ["store"]]
    for i, n in enumerate(v):
        code.extend([["push", 192+i], ["push", n], ["store"]])
    for i in range(len(v)):
        code.extend([["push", 192], ["push", 239], ["read", 192+i], ["pow", i, 1]])
    return "[\n  " + ",\n  ".join(map(json.dumps, code)) + "\n]\n"


if __name__ == "__main__":
    folder = Path(__file__).parent / "examples" / "stack"
    for i, v in enumerate(VECTORS, 1):
        source = generate(v)
        program = b"".join(assemble(stack, parse(stack, source)))
        mem = execute(stack, program)
        (folder/f"v{i}.json").write_text(source)
        (folder/f"v{i}.csv").write_text(dump(stack, mem, 192, 199))
