import argparse
from codec import assemble
from pathlib import Path
from isa import MODELS, model, parse


def main():
    cli = argparse.ArgumentParser(description="Assembler for the three educational VMs")
    cli.add_argument("model", choices=MODELS)
    cli.add_argument("source", type=Path)
    cli.add_argument("output", type=Path)
    cli.add_argument("--test", action="store_true")
    cli.add_argument("--ir", action="store_true", help="show named fields")
    args = cli.parse_args()
    try:
        machine = model(args.model)
        code = parse(machine, args.source.read_text(encoding="utf-8-sig"))
        if args.ir or not hasattr(machine, 'LAYOUT'):
            for op in code:
                print(op)
        if not hasattr(machine, "LAYOUT"):
            return
        chunks = assemble(machine, code)
        binary = b"".join(chunks)
        if args.source.resolve() == args.output.resolve():
            raise ValueError("input and output must differ")
        args.output.write_bytes(binary)
        if args.test:
            for chunk in chunks:
                print(", ".join(f"0x{byte:02X}" for byte in chunk))
        print(f"{len(binary)} bytes")
    except (OSError, ValueError, ImportError) as exc:
        cli.error(str(exc))


if __name__ == "__main__":
    main()
