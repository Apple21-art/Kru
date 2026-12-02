#!/usr/bin/env python3
"""Assemble the KFP ledger or refresh it with the offline developer originator."""
import argparse
from pathlib import Path
import subprocess as S

ROOT = Path(__file__).resolve().parents[2]
RUNTIME = ROOT / "runtime/kfp169"
FLAGS = (
    "-O3", "-march=x86-64", "-ffreestanding", "-fno-builtin", "-fno-ident",
    "-fno-asynchronous-unwind-tables", "-fno-unwind-tables",
    "-fno-stack-protector", "-fPIC", "-Wall", "-Wextra", "-Werror",
)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--refresh-ledger", action="store_true")
    parser.add_argument("--output", type=Path, default=ROOT / "build/r169/libkru_kfp169.o")
    args = parser.parse_args()
    ledger = RUNTIME / "kfp169.S"
    if args.refresh_ledger:
        S.run(["gcc", *FLAGS, "-S", RUNTIME / "kfp169.c", "-o", ledger], check=True)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    S.run(["as", "--64", "-o", args.output, ledger], check=True)
    S.run(["strip", "--strip-unneeded", args.output], check=True)
    if S.check_output(["nm", "-u", args.output]).strip():
        raise SystemExit("KFP has a host dependency")


if __name__ == "__main__":
    main()
