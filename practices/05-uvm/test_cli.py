"""End-to-end tests, including malformed inputs and aliasing of code and data."""
from pathlib import Path
import random
import subprocess
import sys
import tempfile
import unittest

import acc
from isa import instruction, model, parse
from codec import assemble, decode
from interpreter import dump, execute, Memory


ROOT = Path(__file__).resolve().parent
CASES = [("reg", "asm", "xml", 1024, 1039, 24),
         ("stack", "json", "csv", 192, 199, 12),
         ("acc", "csv", "json", 1024, 1028, 18)]


def cli(script, *args, status=0):
    proc = subprocess.run([sys.executable, ROOT/script, *map(str, args)],
                          capture_output=True, encoding="utf-8", errors="replace")
    if proc.returncode != status:
        raise AssertionError((script, proc.returncode, proc.stderr))
    return proc.stdout


class Integration(unittest.TestCase):
    def test_examples(self):
        with tempfile.TemporaryDirectory() as temp:
            binary = Path(temp)/"machine code.bin"
            for name, ext, fmt, start, end, size in CASES:
                folder = ROOT/"examples"/name
                log = cli("assembler.py", name, folder/f"spec.{ext}", binary, "--test", "--ir")
                self.assertEqual(len(binary.read_bytes()), size)
                self.assertIn(f"{size} bytes", log)
                self.assertEqual(log.count("A="), 4)
                self.assertEqual(log.count("0x"), size)
                for i in range(1, 4):
                    with self.subTest(architecture=name, vector=i):
                        output = Path(temp)/f"memory.{fmt}"
                        cli("assembler.py", name, folder/f"v{i}.{ext}", binary)
                        cli("interpreter.py", name, binary, output, start, end)
                        self.assertEqual(output.read_text(), (folder/f"v{i}.{fmt}").read_text())

    def test_reject_bad_input_before_overwrite(self):
        with tempfile.TemporaryDirectory() as temp:
            source, out = Path(temp)/"input.csv", Path(temp)/"out"
            source.write_text("store,-1\n")
            out.write_text("old")
            cli("assembler.py", "acc", source, out, status=2)
            self.assertEqual(out.read_text(), "old")
            source.write_bytes(bytes.fromhex("8f 01"))
            cli("interpreter.py", "acc", source, out, 1, 6, status=2)
            self.assertEqual(out.read_text(), "old")

    def test_shared_memory(self):
        # The second instruction edits the constant of the next ldi at offset 11.
        program = parse(acc, "ldi,42\nstore,11\nldi,1\nstore,100")
        mem = execute(acc, b"".join(assemble(acc, program)))
        self.assertEqual(mem[11], 42)
        self.assertEqual(mem[100], 42)
        for start, end in [(-1, 3), (3, 1), (0, 65536), (1, 2**31)]:
            with self.assertRaises(ValueError):
                dump(acc, mem, start, end)

    def test_invalid_images(self):
        for binary in (b"", b"\x00", b"\x8f\x01", b"\xe3\x00\x80"):
            with self.assertRaises(ValueError):
                execute(acc, binary)
        self.assertEqual(Memory(b"\0")[2**31-1], 0)

    def test_roundtrip(self):
        rng = random.Random(2026)
        for name, *_ in CASES:
            machine = model(name)
            for mnemonic, layout in machine.LAYOUT.items():
                for _ in range(100):
                    data = []
                    for i, bits in enumerate(layout.widths[1:], 1):
                        raw = rng.randrange(1 << bits)
                        if i == layout.signed:
                            raw -= 1 << (bits-1)
                        data.append(raw)
                    op = instruction(machine.SPEC, mnemonic, data)
                    self.assertEqual(decode(machine, layout.pack(op), 0), (op, layout.size))
