"""Create three explicit register programs and their XML reference dumps."""
from pathlib import Path
from codec import assemble
from interpreter import execute, dump
from isa import parse
import reg

VECTORS = [[-3, 0, 4, -7, 12, -1, 8, -9],
           [0, 1, 2, 3, 4, 5, 6, 7],
           [-1, -2, -3, -1024, -67108864, 67108863, 8, 0]]


def generate(v):
    code = ["ldi r0, 1024"]
    for i, n in enumerate(v):
        code.extend([f"ldi r1, {n}", f"store {i}, r0, r1"])
    for i in range(len(v)):
        code.extend([f"ldi r2, {1024+i}", "read r3, r2", f"ldi r4, {1032+i}", "abs r4, r3"])
    return "\n".join(code) + "\n"


if __name__ == "__main__":
    folder = Path(__file__).parent / "examples" / "reg"
    for i, v in enumerate(VECTORS, 1):
        source = generate(v)
        program = b"".join(assemble(reg, parse(reg, source)))
        mem = execute(reg, program)
        (folder/f"v{i}.asm").write_text(source)
        (folder/f"v{i}.xml").write_text(dump(reg, mem, 1024, 1039))
