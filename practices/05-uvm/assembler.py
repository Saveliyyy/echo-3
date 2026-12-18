import argparse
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
        if args.ir or args.test:
            for op in code:
                print(op)
    except (OSError, ValueError, ImportError) as exc:
        cli.error(str(exc))


if __name__ == "__main__":
    main()
