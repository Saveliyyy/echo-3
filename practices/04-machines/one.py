"""Two-pass assembler for the decimal accumulator machine."""
import argparse
from pathlib import Path
import re

OPS = "const get put ld st add sub jpos jz j halt".split()
CODES = {op: i for i, op in enumerate(OPS)}
NO_ARGUMENT = {"get", "put", "halt"}


def first_pass(source):
    table, code = {}, []
    for line, raw in enumerate(source.splitlines(), 1):
        words = raw.partition("#")[0].lower().split()
        if not words:
            continue
        if words[0] not in CODES:
            label = words.pop(0).removesuffix(":")
            if not label.isidentifier() or label in table or label in CODES:
                raise ValueError(f"{line}: invalid or repeated label {label}")
            table[label] = len(code)
        if not words or words[0] not in CODES:
            raise ValueError(f"{line}: expected instruction")
        op, *args = words
        if len(args) > 1 or (args and op in NO_ARGUMENT) or (
                not args and op not in NO_ARGUMENT and op != "const"):
            raise ValueError(f"{line}: operand count for {op}")
        arg = args[0] if args else "0"
        code.append((op, int(arg) if re.fullmatch(r"[+-]?\d+", arg) else arg))
    if len(code) > 1000:
        raise ValueError("program exceeds memory")
    return table, code


def second_pass(table, code):
    out = []
    for op, arg in code:
        if isinstance(arg, str):
            if arg not in table:
                raise ValueError(f"unknown symbol {arg}")
            arg = table[arg]
        if op != "const" and not 0 <= arg < 1000:
            raise ValueError(f"address out of range {arg}")
        out.append((op, arg))
    return out


def encode(code):
    return [1000*CODES[op] + arg for op, arg in code]


def execute(words, read, write, limit=100000):
    if len(words) > 1000:
        raise ValueError("program too long")
    memory = list(words) + [0]*(1000-len(words))
    pc = acc = 0
    for _ in range(limit):
        if not 0 <= pc < len(memory):
            raise ValueError("PC out of range")
        opcode, addr = divmod(memory[pc], 1000)
        if not 1 <= opcode < len(OPS):
            raise ValueError(f"bad opcode at {pc}")
        pc += 1
        op = OPS[opcode]
        if op == "get":
            acc = read()
        elif op == "put":
            write(acc)
        elif op == "ld":
            acc = memory[addr]
        elif op == "st":
            memory[addr] = acc
        elif op == "add":
            acc += memory[addr]
        elif op == "sub":
            acc -= memory[addr]
        elif op == "j" or (op == "jpos" and acc > 0) or (op == "jz" and acc == 0):
            pc = addr
        elif op == "halt":
            return memory
    raise RuntimeError("step limit reached")


if __name__ == "__main__":
    cli = argparse.ArgumentParser()
    cli.add_argument("file", type=Path, nargs="?", default=Path(__file__).with_name("sum.asm"))
    cli.add_argument("--list", action="store_true")
    args = cli.parse_args()
    symbols, ir = first_pass(args.file.read_text(encoding="utf-8"))
    resolved = second_pass(symbols, ir)
    binary = encode(resolved)
    if args.list:
        print(symbols)
        for i, (before, after) in enumerate(zip(ir, resolved)):
            print(f"{i:3} {str(before):18} {str(after):15} {binary[i]:05}")
        print(binary)
    else:
        execute(binary, lambda: int(input("<- ")), lambda v: print("->", v))
