"""Golden file checks. Run after make, including on machines without a display."""
from pathlib import Path
import struct
import subprocess
import tempfile


def run(cmd, *args, status=0):
    p = subprocess.run([str(Path("build") / cmd), *args], capture_output=True, text=True)
    assert p.returncode == status, (cmd, p.stderr)
    return p.stdout.splitlines()


with tempfile.TemporaryDirectory() as temp:
    root = Path(temp)
    data = root / "data.bin"
    run("bytes", data)
    assert data.read_bytes() == struct.pack("<8I", 10, *range(1, 8))
    data.write_bytes(struct.pack("<8I", 0xFE01020A, *range(7)))
    assert run("bytes", "--read", data)[-8] == "fe01020a"
    data.write_bytes(b"\x01" * 31)
    run("bytes", "--read", data, status=1)
    (root / ".hidden").touch()
    (root / "dir").mkdir()
    assert set(run("list", root)) == {"dir", "data.bin"}
    listing = run("list", "-l", root)
    assert any(line.startswith("d") and line.endswith(" dir") for line in listing)
    run("list", "-X", status=2)
    assert run("packed") == ["c: 0", "s: 1", "d: 3"]
    print("Native layout", run("offsets"), "packed", run("packed"))


def pixel(scene, x, y):
    raw = Path(f"build/scene{scene}.bmp").read_bytes()
    start, = struct.unpack_from("<I", raw, 10)
    w, h = struct.unpack_from("<ii", raw, 18)
    bpp, = struct.unpack_from("<H", raw, 28)
    assert (w, abs(h), bpp) == (800, 480, 32)
    pos = start + ((h-1-y if h > 0 else y)*w + x)*4
    return raw[pos:pos+3][::-1].hex()


assert pixel(1, 0, 0) == "ffffff" and pixel(1, 400, 240) == "000000"
assert pixel(2, 0, 0) == "101010"
assert pixel(3, 0, 367) == "6091a9"
assert pixel(4, 32, 404) == "1d3e51"
print("OK: bytes, truncated input, offsets, ls, SDL scenes 1-4")
