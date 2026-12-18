"""Portable subset for a Windows machine with Python and no C compiler."""
from pathlib import Path
from subprocess import run
from sys import executable

root = Path(__file__).resolve().parent
for directory, command in [("03-languages", ["check.py"]),
                           ("04-machines", ["check.py"]),
                           ("05-uvm", ["-m", "unittest", "discover", "-v"])]:
    print(f"\n--- {directory} ---", flush=True)
    run([executable, "-X", "utf8", *command], cwd=root/directory, check=True)
print("\nPython checks completed. For C, SDL, Lua, JNI and Wasm run make check in Linux.")
