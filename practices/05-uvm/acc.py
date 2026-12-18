"""Variant 3. CSV assembly for a single accumulator."""
import csv
import io
from isa import instruction

SPEC = {"ldi": (143, 1), "read": (227, 1), "store": (251, 1), "sgn": (48, 1)}


def parse(source):
    reader = csv.reader(io.StringIO(source), skipinitialspace=True, strict=True)
    try:
        for record in reader:
            if not record:
                continue
            if len(record) != 2:
                raise ValueError("two CSV fields required")
            name, number = (item.strip() for item in record)
            yield instruction(SPEC, name.lower(), [int(number, 10)])
    except (csv.Error, ValueError) as exc:
        raise ValueError(f"CSV line {reader.line_num}: {exc}") from exc
