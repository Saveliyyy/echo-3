"""Stack and register interpreters with independent execution state."""
import argparse
from pathlib import Path
import operator
import struct

MATH = {"add": operator.add, "sub": operator.sub, "mul": operator.mul}
STACK = {"push": 1, "pop": 0, "dup": 0, "get": 0, "put": 0, "add": 0,
         "sub": 0, "mul": 0, "jz": 1, "j": 1, "halt": 0}
REGS = {"move": 2, "get": 1, "put": 1, "add": 3, "sub": 3, "mul": 3,
        "jz": 2, "j": 1, "halt": 0}
MAGIC = b"SV1\x00"


def validate(code, spec):
    for pc, (op, *args) in enumerate(code):
        if spec.get(op) != len(args):
            raise ValueError(f"bad instruction at {pc}")
        if op in ("j", "jz") and not 0 <= args[-1] < len(code):
            raise ValueError(f"bad jump at {pc}")
        if spec is REGS:
            indices = args[:-1] if op in ("move", "jz", "j") else args
            if any(not 0 <= r < 16 for r in indices):
                raise ValueError(f"bad register at {pc}")


def save(path, code):
    validate(code, STACK)
    data = bytearray(MAGIC)
    for op, *args in code:
        data.append(list(STACK).index(op))
        if args:
            data.extend(struct.pack("<i", args[0]))
    Path(path).write_bytes(data)


def load(path):
    data = Path(path).read_bytes()
    if not data.startswith(MAGIC):
        raise ValueError("bad bytecode header")
    cursor, code = len(MAGIC), []
    while cursor < len(data):
        op = data[cursor]
        cursor += 1
        if op >= len(STACK):
            raise ValueError("unknown opcode")
        name = list(STACK)[op]
        size = STACK[name]*4
        if cursor + size > len(data):
            raise ValueError("short operand")
        code.append((name, *struct.unpack("<i" if size else "", data[cursor:cursor+size])))
        cursor += size
    validate(code, STACK)
    return code


def stack_vm(code, read, write, limit=100000):
    validate(code, STACK)
    items = []
    pc = 0
    for _ in range(limit):
        if pc >= len(code):
            raise ValueError("missing halt")
        op, *a = code[pc]
        pc += 1
        need = 2 if op in MATH else int(op in {"put", "pop", "jz", "dup"})
        if len(items) < need:
            raise ValueError("stack underflow")
        if op == "halt":
            return items
        if op == "push":
            items.append(a[0])
        elif op == "pop":
            items.pop()
        elif op == "dup":
            items.append(items[-1])
        elif op == "get":
            items.append(read())
        elif op == "put":
            write(items.pop())
        elif op in MATH:
            right, left = items.pop(), items.pop()
            items.append(MATH[op](left, right))
        elif op == "j" or (op == "jz" and items.pop() == 0):
            pc = a[0]
        if len(items) > 16:
            raise OverflowError("stack overflow")
    raise RuntimeError("step limit reached")


def reg_vm(code, read, write, limit=100000):
    validate(code, REGS)
    regs = [0]*16
    pc = 0
    for _ in range(limit):
        if pc >= len(code):
            raise ValueError("missing halt")
        op, *a = code[pc]
        pc += 1
        if op == "halt":
            return regs
        if op == "move":
            regs[a[0]] = a[1]
        elif op == "get":
            regs[a[0]] = read()
        elif op == "put":
            write(regs[a[0]])
        elif op in MATH:
            regs[a[0]] = MATH[op](regs[a[1]], regs[a[2]])
        elif op == "j" or (op == "jz" and regs[a[0]] == 0):
            pc = a[-1]
    raise RuntimeError("step limit reached")


def program(target, abc=None):
    if abc is None:
        if target == "stack":
            return [("push", 0), ("get",), ("dup",), ("jz", 6), ("add",),
                    ("j", 1), ("pop",), ("put",), ("halt",)]
        return [("move", 0, 0), ("get", 1), ("jz", 1, 5), ("add", 0, 0, 1),
                ("j", 1), ("put", 0), ("halt",)]
    a, b, c = abc
    if target == "stack":
        return [("push", b), ("dup",), ("mul",), ("push", 4), ("push", a),
                ("mul",), ("push", c), ("mul",), ("sub",), ("put",), ("halt",)]
    return [("move", 0, a), ("move", 1, b), ("move", 2, c), ("move", 3, 4),
            ("mul", 4, 1, 1), ("mul", 5, 0, 2), ("mul", 5, 3, 5),
            ("sub", 6, 4, 5), ("put", 6), ("halt",)]


if __name__ == "__main__":
    cli = argparse.ArgumentParser()
    cli.add_argument("target", choices=["stack", "reg"])
    cli.add_argument("--disc", nargs=3, type=int, metavar=("A", "B", "C"))
    source = cli.add_mutually_exclusive_group()
    source.add_argument("--save", type=Path)
    source.add_argument("--load", type=Path)
    args = cli.parse_args()
    if (args.save or args.load) and args.target != "stack":
        cli.error("only the stack VM supports files")
    listing = load(args.load) if args.load else program(args.target, args.disc)
    if args.save:
        save(args.save, listing)
    run = stack_vm if args.target == "stack" else reg_vm
    run(listing, lambda: int(input("<- ")), lambda v: print("->", v))
