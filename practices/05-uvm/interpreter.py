"""Interpreter: fetch from the same address space that STORE can modify."""
import argparse
from pathlib import Path
from codec import decode
from isa import MODELS, model

LIMIT = 1 << 31


def address(n):
    if not 0 <= n < LIMIT:
        raise ValueError(f"address out of range: {n}")
    return n


class Memory:
    def __init__(self, data):
        if not data or len(data) > LIMIT:
            raise ValueError("invalid binary length")
        self.cells = dict(enumerate(data))
        self.end = len(data)

    def __len__(self):
        return self.end

    def __getitem__(self, key):
        if isinstance(key, slice):
            return bytes(self.cells[i] for i in range(*key.indices(self.end)))
        return self.cells.get(address(key), 0)

    def __setitem__(self, key, value):
        self.cells[address(key)] = value


def execute(machine, binary):
    memory = Memory(binary)
    cpu = machine.CPU()
    pc = 0
    while pc < len(memory):
        try:
            op, next_pc = decode(machine, memory, pc)
            cpu.step(op, memory)
        except (ValueError, OverflowError) as exc:
            raise ValueError(f"PC={pc}: {exc}") from exc
        pc = next_pc
    return memory


def dump(machine, memory, start, end):
    address(start)
    address(end)
    if start > end or end-start >= 65536:
        raise ValueError("expected an inclusive range of 1..65536 cells")
    return machine.serialize([(i, memory[i]) for i in range(start, end+1)])


def main():
    cli = argparse.ArgumentParser(description="Run UVM binary and dump a closed address range")
    cli.add_argument("model", choices=MODELS)
    cli.add_argument("binary", type=Path)
    cli.add_argument("output", type=Path)
    cli.add_argument("start", type=int)
    cli.add_argument("end", type=int)
    args = cli.parse_args()
    try:
        if args.binary.resolve() == args.output.resolve():
            raise ValueError("binary and output must differ")
        machine = model(args.model)
        memory = execute(machine, args.binary.read_bytes())
        text = dump(machine, memory, args.start, args.end)
        args.output.write_text(text, encoding="utf-8", newline="\n")
    except (OSError, ValueError, ImportError) as exc:
        cli.error(str(exc))


if __name__ == "__main__":
    main()
