"""Build three examples and their JSON memory dumps."""
from pathlib import Path
from codec import assemble
from interpreter import execute, dump
from isa import parse
import acc

VECTORS = [[-7, 0, 5, -12, 8],
           [0, 0, -1, 0, 1],
           [-1073741824, 1073741823, -1024, 512, 0]]


def generate(v):
    code = []
    for i, n in enumerate(v):
        code.extend([f"ldi,{n}", f"store,{1024+i}"])
    for i in range(len(v)):
        code.extend([f"sgn,{1024+i}", f"store,{1024+i}"])
    return "\n".join(code) + "\n"


if __name__ == "__main__":
    folder = Path(__file__).parent / "examples" / "acc"
    for i, v in enumerate(VECTORS, 1):
        source = generate(v)
        program = b"".join(assemble(acc, parse(acc, source)))
        mem = execute(acc, program)
        (folder/f"v{i}.csv").write_text(source)
        (folder/f"v{i}.json").write_text(dump(acc, mem, 1024, 1028))
