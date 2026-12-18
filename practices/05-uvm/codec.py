"""Bit packing. Fields are stored from the least significant bit upwards."""
from dataclasses import dataclass
from isa import instruction


@dataclass(frozen=True)
class Layout:
    size: int
    widths: tuple[int, ...]
    signed: int | None = None  # index including opcode, which is field zero

    def pack(self, op):
        fields = (op.opcode, *op.values)
        word = shift = 0
        for i, (n, width) in enumerate(zip(fields, self.widths, strict=True)):
            mask = (1 << width) - 1
            lo = -(1 << (width-1)) if i == self.signed else 0
            # Also accept an unsigned spelling of the raw signed bit pattern.
            if not lo <= n <= mask:
                raise ValueError(f"{op.name}: {'ABCD'[i]}={n} does not fit in {width} bits")
            word |= (n & mask) << shift
            shift += width
        return word.to_bytes(self.size, "little")

    def unpack(self, data):
        if len(data) != self.size:
            raise ValueError("truncated instruction")
        bits = int.from_bytes(data, "little")
        vals = []
        for i, width in enumerate(self.widths):
            n = bits & ((1 << width) - 1)
            if i == self.signed and n & (1 << (width-1)):
                n -= 1 << width
            vals.append(n)
            bits >>= width
        if bits:
            raise ValueError("reserved bits must be zero")
        return vals


def assemble(machine, program):
    return [machine.LAYOUT[op.name].pack(op) for op in program]


def decode(machine, data, pc):
    if not 0 <= pc < len(data):
        raise ValueError(f"invalid program counter {pc}")
    opcode = data[pc] & machine.OP_MASK
    for name, (code, _) in machine.SPEC.items():
        if opcode == code:
            layout = machine.LAYOUT[name]
            fields = layout.unpack(data[pc:pc+layout.size])
            return instruction(machine.SPEC, name, fields[1:]), pc + layout.size
    raise ValueError(f"unknown opcode {opcode} at {pc}")
