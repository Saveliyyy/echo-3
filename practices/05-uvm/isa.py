"""Shared typed representation of the three instruction sets."""
from dataclasses import dataclass
from importlib import import_module

MODELS = ("reg", "stack", "acc")


def model(name):
    if name not in MODELS:
        raise ValueError(f"unknown architecture {name!r}")
    return import_module(name)


@dataclass(frozen=True)
class Instruction:
    name: str
    opcode: int
    values: tuple[int, ...]

    def fields(self):
        return dict(zip("ABCD", (self.opcode, *self.values)))

    def __str__(self):
        return ", ".join(f"{key}={value}" for key, value in self.fields().items())


def instruction(spec, name, args):
    if not isinstance(name, str) or name not in spec:
        raise ValueError(f"unknown mnemonic {name!r}")
    opcode, arity = spec[name]
    if len(args) != arity or any(type(x) is not int for x in args):
        raise ValueError(f"{name} needs {arity} integer operands")
    return Instruction(name, opcode, tuple(args))


def parse(machine, source):
    rows = list(machine.parse(source))
    if not rows:
        raise ValueError("empty program")
    return rows
