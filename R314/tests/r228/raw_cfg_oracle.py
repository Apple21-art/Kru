#!/usr/bin/env python3
"""Differential oracle for raw reducible and irreducible i32 control flow."""
import operator
from pathlib import Path
import random
import subprocess
import sys
import tempfile

sys.dont_write_bytecode = True
from entry_packet import encode_packet

ROOT = Path(__file__).resolve().parents[2]
OPERATIONS = {
    2: operator.add, 3: operator.sub, 4: operator.mul, 9: operator.eq,
    11: lambda a, _: a, 12: lambda a, b: (a ^ 0x80000000) < (b ^ 0x80000000),
    14: operator.eq, 15: operator.add, 16: operator.sub, 19: operator.and_,
    20: operator.xor, 21: operator.or_,
}


def generate(rng):
    blocks, registers = rng.randrange(2, 10), rng.randrange(6, 16)
    records = [(1, 0, 0, 0, rng.randrange(1, 12)), (1, 1, 0, 0, 1)]
    records.extend((1, r, 0, 0, rng.getrandbits(32)) for r in range(2, registers))
    entries = []
    for _ in range(blocks):
        entries.append(len(records))
        records.extend(((8, 0, 0, 0, -1), (16, 0, 0, 1, 0)))
        for _ in range(rng.randrange(2, 9)):
            dest, left, right = (rng.randrange(2, registers) for _ in range(3))
            records.append((rng.choice(tuple(OPERATIONS)), dest, left, right, 0))
        records.extend(((8, 0, rng.randrange(2, registers), 0, -2), (7, 0, 0, 0, -2)))
    last = len(records)
    records.append((6, rng.randrange(2, registers), 0, 0, 0))
    for i, (op, dst, a, b, imm) in enumerate(records):
        if op in (7, 8):
            records[i] = (op, dst, a, b, last if imm == -1 else rng.choice(entries))
    return records, registers


def interpret(records, count):
    values, pc = [0]*count, 0
    for _ in range(200):
        op, dst, a, b, imm = records[pc]
        pc += 1
        if op == 1:
            values[dst] = imm
        elif op == 8:
            if values[a] == 0:
                pc = imm
        elif op == 7:
            pc = imm
        elif op == 6:
            return values[dst] & 255
        else:
            values[dst] = OPERATIONS[op](values[a], values[b]) & 0xffffffff
    raise AssertionError("generator exceeded the oracle instruction bound")


def main():
    with tempfile.TemporaryDirectory() as tmp:
        raw, old, new = (Path(tmp)/name for name in ("input", "old", "new"))
        for seed in range(2500):
            records, count = generate(random.Random(seed))
            raw.write_bytes(encode_packet(records, [1]*count))
            expected = interpret(records, count)
            for compiler, output, flags in (
                (ROOT/"tests/r227/reference-r226-wide", old, ()),
                (ROOT/"kru-wide180", new, ("--ssa-cfg",)),
            ):
                output.unlink(missing_ok=True)
                subprocess.run((compiler, raw, output, *flags), check=True, timeout=5)
                result = subprocess.run((output,), capture_output=True, timeout=5)
                assert (result.returncode, result.stdout, result.stderr) == (expected, b"", b""), seed
    print("R228 raw CFG oracle: 2,500 Machine programs matched the interpreter and R226")


if __name__ == "__main__":
    main()
