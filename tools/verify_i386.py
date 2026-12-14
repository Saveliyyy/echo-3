"""Optional i386 replay on machines lacking the Linux IA32 compatibility layer.

Install unicorn 2.1.4 and pyelftools 0.33. Only the test ELF emitted by this
project is supported. No guest syscalls are forwarded to the host.
"""
import sys
from pathlib import Path
from elftools.elf.elffile import ELFFile
from unicorn import Uc, UC_ARCH_X86, UC_MODE_32, UC_HOOK_INTR
from unicorn.x86_const import (UC_X86_REG_EAX, UC_X86_REG_EBX, UC_X86_REG_ECX,
                               UC_X86_REG_EDX, UC_X86_REG_ESP, UC_X86_REG_CR4)

def verify(path):
    cpu = Uc(UC_ARCH_X86, UC_MODE_32)
    output = bytearray()
    result = []
    def interrupt(machine, number, _):
        call = machine.reg_read(UC_X86_REG_EAX)
        arg = machine.reg_read(UC_X86_REG_EBX)
        if number == 0x80 and call == 4 and arg == 1:
            size = machine.reg_read(UC_X86_REG_EDX)
            if size > 100:
                raise ValueError("unexpected output length")
            output.extend(machine.mem_read(machine.reg_read(UC_X86_REG_ECX), size))
            machine.reg_write(UC_X86_REG_EAX, size)
        elif number == 0x80 and call in (1,252):
            result.append(arg)
            machine.emu_stop()
        else:
            raise ValueError(f"unhandled interrupt {number}, call {call}")
    with path.open("rb") as source:
        elf = ELFFile(source)
        assert elf.elfclass == 32 and elf.header.e_machine == "EM_386"
        pages = set()
        for part in elf.iter_segments(type="PT_LOAD"):
            addr = part.header.p_vaddr
            for page in range(addr & ~4095, addr + part.header.p_memsz,4096):
                if page not in pages:
                    cpu.mem_map(page,4096)
                    pages.add(page)
            cpu.mem_write(addr,part.data())
        cpu.mem_map(0x70000000, 0x200000)
        cpu.reg_write(UC_X86_REG_ESP,0x701ffff0)
        cpu.reg_write(UC_X86_REG_CR4,cpu.reg_read(UC_X86_REG_CR4) | 0x600)
        cpu.hook_add(UC_HOOK_INTR,interrupt)
        cpu.emu_start(elf.header.e_entry,0,count=100_000_000)
    if result != [0] or output != b"ECHO-3  ptr=32  hash=2e16b679\n":
        raise RuntimeError((result,output))
    print(output.decode(),end="")

if __name__ == "__main__":
    verify(Path(sys.argv[1] if len(sys.argv)>1 else "zig-out/bin/check-i386"))
