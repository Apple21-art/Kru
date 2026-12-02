"""Compare compiled Kru numerics with a 110-decimal-digit development oracle."""
import argparse
import ctypes as C
import json
import math
import mmap
from pathlib import Path
import random
import struct
import subprocess
import tempfile

import mpmath as mp

SIGN = 1 << 63
MASK = (1 << 64) - 1
QUIET_BIT = 1 << 51
PAGE = mmap.PAGESIZE
mp.mp.dps = 110


def bits(value):
    return struct.unpack("<Q", struct.pack("<d", value))[0]


def order(value):
    return (value ^ MASK) if value & SIGN else value | SIGN


def from_bits(value):
    return struct.unpack("<d", struct.pack("<Q", value))[0]


def neighbors(center, count=3):
    yield center
    lower = upper = center
    for _ in range(count):
        lower = math.nextafter(lower, -math.inf)
        upper = math.nextafter(upper, math.inf)
        yield lower
        yield upper


def score(got, expected):
    if math.isnan(expected):
        quiet_nan = (got & (SIGN - 1)) >= bits(math.inf) + QUIET_BIT
        return 0 if quiet_nan else math.inf
    wanted = bits(expected)
    if not math.isfinite(expected) or abs(expected) <= from_bits(1):
        return 0 if got == wanted else math.inf
    if (got & (SIGN - 1)) >= bits(math.inf):
        return math.inf
    return abs(order(got) - order(wanted))


def compile_function(root, directory, module, name):
    source, elf = directory / "case.kru", directory / "case.elf"
    source.write_text(
        f"use std::math::real160::{module} as op;\n"
        f"pub fn main(x:u64)->u64{{ret op::{name}(x)}}\n"
    )
    result = subprocess.run([root / "kru", "fast-build", source, elf], capture_output=True, timeout=20)
    if result.returncode:
        raise RuntimeError(result.stderr.decode(errors="replace"))
    code = elf.read_bytes()
    assert code[0x204] == 0xe8, "entry wrapper no longer starts its main call at 0x204"
    offset = 0x209 + struct.unpack_from("<i", code, 0x205)[0]
    assert 0 <= offset < len(code)
    size = (len(code) + PAGE - 1) & -PAGE
    image = mmap.mmap(-1, size, prot=mmap.PROT_READ | mmap.PROT_WRITE)
    image.write(code)
    address = C.addressof(C.c_char.from_buffer(image))
    protect = C.CDLL(None, use_errno=True).mprotect
    protect.argtypes = [C.c_void_p, C.c_size_t, C.c_int]
    if protect(address, size, mmap.PROT_READ | mmap.PROT_EXEC):
        raise OSError(C.get_errno(), "mprotect")
    function = C.CFUNCTYPE(C.c_uint64, C.c_uint64)(address + offset)
    return image, function, len(code)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[2])
    parser.add_argument("--output", type=Path)
    parser.add_argument("--pack-sample", action="store_true",
                        help="also check authenticated-pack parity on numerical boundary cases")
    args = parser.parse_args()
    rng = random.Random(168)
    common = [-math.inf, math.inf, math.nan, from_bits(0xfff0000000000042),
              -0.0, 0.0, -5e-324, 5e-324, -2**-1022, 2**-1022]
    angles = common + [rng.uniform(-1e6, 1e6) for _ in range(12000)]
    for k in [0, 1, 2, 3, 10, 255, 1024, 32767, 262143, 636619]:
        for m in [k, -k]:
            angles.extend(neighbors(float(mp.mpf(m) * mp.pi / 2)))
            angles.extend(neighbors(float((mp.mpf(m) + mp.mpf(".5")) * mp.pi / 2)))
    angles.extend(neighbors(1e6))
    angles.extend(neighbors(-1e6))
    limit = float(mp.log(mp.mpf(2)**1025 - mp.mpf(2)**971))
    hyperbolic = common + [rng.uniform(-711, 711) for _ in range(12000)]
    hyperbolic += [rng.uniform(-2, 2) for _ in range(2500)]
    for pivot in [0.5, 20.0, 710.0, limit, 711.0]:
        hyperbolic.extend(neighbors(pivot, 12))
        hyperbolic.extend(neighbors(-pivot, 12))
    hyperbolic += [-644.5860523994072, 657.0166379520597]
    rows = {}
    pack_checks = 0
    if args.pack_sample:
        directory = args.root.resolve() / "runtime/pack164"
        table = (directory / "FUNCTIONS.tsv").read_text().splitlines()[1:]
        entries = {name: ident for ident, name, _ in (line.split("\t") for line in table)}
    with tempfile.TemporaryDirectory(prefix="kru-accuracy-") as tmp:
        for module, names, inputs in [
            ("trig", {"sin": 2, "cos": 2, "tan": 4}, angles),
            ("hyperbolic", {"sinh": 4, "cosh": 3, "tanh": 4}, hyperbolic),
        ]:
            for name, bound in names.items():
                image, function, elf_bytes = compile_function(args.root.resolve(), Path(tmp), module, name)
                max_ulp, mismatches, worst = 0, 0, None
                oracle = getattr(mp, name)
                for value in inputs:
                    if module == "trig" and abs(value) > 1e6 and not (args.root / "stdlib/math/real160/trigred.kru").is_file():
                        expected = math.nan
                    elif value == 0.0 and name in {"sin", "tan", "sinh", "tanh"}:
                        expected = value
                    else:
                        expected = float(oracle(mp.mpf(value)))
                    got = function(bits(value))
                    ulp = score(got, expected)
                    mismatches += ulp > bound
                    if ulp > max_ulp:
                        max_ulp = ulp
                        worst = {"input": hex(bits(value)), "actual": hex(got), "reference": hex(bits(expected))}
                if args.pack_sample:
                    name_in_pack = f"math::real160::{module}::{name}"
                    ident = name_in_pack if (directory / "CATALOG-ID").is_file() else entries[name_in_pack]
                    pivots = (math.pi / 4, math.pi / 2, 1e6) if module == "trig" else (0.5, 20.0, limit)
                    cases = common + [near for pivot in pivots for sign in (-1, 1)
                                      for near in neighbors(sign * pivot, 1)]
                    if worst:
                        cases.append(from_bits(int(worst["input"], 16)))
                    for value in cases:
                        result = subprocess.run([directory / "loader.elf", directory / "math164.kpack",
                                                 ident, str(bits(value))], capture_output=True, timeout=5)
                        assert result.returncode == 0, (name, value, result.stderr)
                        assert result.stdout == struct.pack("<Q", function(bits(value))), (name, value)
                        pack_checks += 1
                image.close()
                rows[name] = dict(samples=len(inputs), maximum_ulp=max_ulp if math.isfinite(max_ulp) else None,
                                  above_target=mismatches, target_ulp=bound, worst=worst, elf_bytes=elf_bytes)
    report = dict(oracle="mpmath 110 decimal digits, rounded to binary64", seed=168,
                  pack_bit_parity_cases=pack_checks, functions=rows)
    rendered = json.dumps(report, indent=2) + "\n"
    if args.output:
        args.output.write_text(rendered)
    print(rendered, end="")
    return any(row["above_target"] for row in rows.values())


if __name__ == "__main__":
    raise SystemExit(main())
