#!/usr/bin/env python3
"""Independent arbitrary-precision oracle; never used by production compilation.

Each generated native function runs in a separate worker, so an unexpected
panic, crash or hang becomes a named failing test, not a lost test report.
"""
from pathlib import Path
import argparse
import ctypes as C
import hashlib
import itertools
import json
import math
import mmap
import platform
import random
import struct
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
SEED = 0x80A8
CTYPES = {"i32": C.c_int32, "u32": C.c_uint32,
          "i64": C.c_int64, "u64": C.c_uint64}


def contract(typ):
    signed = typ.startswith("i")
    specs = [("wrapping", name, 1 if name == "neg" else 2, typ)
             for name in ("add", "sub", "mul", "neg")]
    specs += [("saturating", name, 1 if name in ("abs", "neg") else 2, typ)
              for name in (("add", "sub", "mul", "abs", "neg") if signed
                           else ("add", "sub", "mul"))]
    specs += [("division", name, 2, typ)
              for name in ("div_floor", "div_euclid", "rem_euclid")]
    specs += [("isqrt", "isqrt", 1, typ), ("pow", "pow", 2, typ),
              ("abs_diff", "abs_diff", 2, "u" + typ[1:])]
    if typ.endswith("32"):
        specs += [("widening", "mul", 2, typ[0] + "64")]
    return specs


def limits(typ):
    width = int(typ[1:])
    return (-(1 << (width - 1)), (1 << (width - 1)) - 1) if typ[0] == "i" else (0, (1 << width) - 1)


def arguments(typ, family, name, arity):
    lo, hi = limits(typ)
    width = int(typ[1:])
    rng = random.Random(SEED + width + (typ[0] == "i"))
    edges = sorted({x for x in [lo, lo+1, lo+2, -65536, -46341, -257,
                               -3, -2, -1, 0, 1, 2, 3, 255, 256,
                               46340, 46341, 65535, 65536, hi-2, hi-1, hi]
                    if lo <= x <= hi})
    if family == "pow":
        values = list(itertools.product(edges, [0, 1, 2, 3, 31, 32, 63, 64, 255, (1 << 32)-1]))
        values += [(rng.randint(lo, hi), rng.getrandbits(32)) for _ in range(256)]
    elif arity == 1:
        values = [(x,) for x in edges] + [(rng.randint(lo, hi),) for _ in range(256)]
        if family == "isqrt":
            values = [v for v in values if v[0] >= 0]
            # Independently constructed squares and adjacent values at each bit.
            roots = [0, 1, math.isqrt(hi)] + [1 << k for k in range(width // 2)]
            values += [(r*r+d,) for r in roots for d in (-1, 0, 1) if 0 <= r*r+d <= hi]
    else:
        values = list(itertools.product(edges, repeat=2))
        values += [(rng.randint(lo, hi), rng.randint(lo, hi)) for _ in range(512)]
    if family == "division":
        values = [v for v in values if v[1] != 0 and not (typ[0] == "i" and v == (lo, -1))]
    return values


def expected(typ, family, name, args):
    lo, hi = limits(typ)
    width = int(typ[1:])
    a = args[0]
    b = args[1] if len(args) == 2 else None
    if family in ("wrapping", "saturating", "widening"):
        exact = {"add": lambda: a+b, "sub": lambda: a-b, "mul": lambda: a*b,
                 "neg": lambda: -a, "abs": lambda: abs(a)}[name]()
        if family == "saturating":
            return min(hi, max(lo, exact))
        if family == "widening":
            return exact
        result = exact % (1 << width)
        return result - (1 << width) if typ[0] == "i" and result > hi else result
    if family == "division":
        if name == "div_floor":
            return a // b
        r = a % abs(b)
        return r if name == "rem_euclid" else (a-r) // b
    if family == "isqrt":
        return math.isqrt(a)
    if family == "abs_diff":
        return abs(a-b)
    if family == "pow":
        result = pow(a, b, 1 << width)
        return result - (1 << width) if typ[0] == "i" and result > hi else result
    raise AssertionError(family)


def worker(typ, family, name, arity, result_type):
    folder = ROOT / "build/r80/oracle"
    folder.mkdir(parents=True, exist_ok=True)
    tag = f"{typ}-{family}-{name}"
    source = folder / (tag + ".kru")
    output = folder / (tag + ".elf")
    params = f"a:{typ}" + (f",b:{'u32' if family == 'pow' else typ}" if arity == 2 else "")
    # Resolver aliases are lexical, so tested uses the full qualified name;
    # imports follow it to keep this callable function immediately after main.
    qualified = f"math::{typ}::{name}" if family == name else f"math::{typ}::{family}::{name}"
    source.write_text("pub fn main()->i32 {ret 0}\n"
                      f"fn tested({params})->{result_type} {{ret {qualified}({('a,b' if arity == 2 else 'a')})}}\n"
                      f"use std::math::{typ}::{family};\n")
    cp = subprocess.run([ROOT / "kru", "fast-build", source, output], capture_output=True, timeout=20)
    if cp.returncode:
        raise AssertionError(f"native build failed: {cp.stderr.decode(errors='replace')}")
    data = output.read_bytes()
    # This is the documented scalar ELF startup call used by earlier oracles.
    assert data[:4] == b"\x7fELF" and data[0x200:0x205] == bytes.fromhex("48 8b 3c 24 e8")
    offset = 0x209 + struct.unpack_from("<i", data, 0x205)[0]
    assert data[offset:offset+8] == bytes.fromhex("48 c7 c0 00 00 00 00 c3")
    offset += 8
    assert 0 <= offset < len(data)
    argtypes = [CTYPES[typ]] + ([C.c_uint32 if family == "pow" else CTYPES[typ]] if arity == 2 else [])
    values = arguments(typ, family, name, arity)
    memory = mmap.mmap(-1, len(data), prot=mmap.PROT_READ | mmap.PROT_WRITE | mmap.PROT_EXEC)
    try:
        memory.write(data)
        fn = C.CFUNCTYPE(CTYPES[result_type], *argtypes)(C.addressof(C.c_char.from_buffer(memory)) + offset)
        for args in values:
            want = expected(typ, family, name, args)
            actual = fn(*args)
            if actual != want:
                raise AssertionError(f"{tag}{args}: got {actual}, expected {want}")
        del fn
    finally:
        memory.close()
    return {"type": typ, "family": family, "function": name, "result_type": result_type,
            "calls": len(values), "elf_sha256": hashlib.sha256(data).hexdigest(), "elf_bytes": len(data)}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--worker", nargs=5)
    parser.add_argument("--json", type=Path, default=ROOT / "docs/verification/r80/integer-oracle.json")
    parser.add_argument("--expect-missing", action="store_true", help="RED gate: verify every promised API is unavailable")
    opts = parser.parse_args()
    if opts.worker:
        typ, family, name, arity, result_type = opts.worker
        print(json.dumps(worker(typ, family, name, int(arity), result_type)))
        return
    results = []
    missing = 0
    for typ in CTYPES:
        for family, name, arity, result_type in contract(typ):
            cp = subprocess.run([sys.executable, __file__, "--worker", typ, family, name, str(arity), result_type],
                                capture_output=True, text=True, timeout=30)
            if opts.expect_missing:
                assert cp.returncode != 0 and "library not found" in cp.stderr, (typ, family, name, cp.stdout, cp.stderr)
                missing += 1
                continue
            assert cp.returncode == 0, (typ, family, name, cp.returncode, cp.stdout, cp.stderr)
            result = json.loads(cp.stdout)
            results.append(result)
            print(f"PASS {typ} {family}.{name}: {result['calls']} full-width calls", flush=True)
    if opts.expect_missing:
        print(f"RED confirmed: all {missing} promised functions are absent in R79")
        return
    report = {"revision": "R80", "seed": SEED, "python": platform.python_version(),
              "platform": platform.platform(), "programs": len(results),
              "native_calls": sum(r["calls"] for r in results), "results": results,
              "scope": "scalar library subset; not whole-Codex conformance or the 100k-program gate"}
    opts.json.parent.mkdir(parents=True, exist_ok=True)
    opts.json.write_text(json.dumps(report, indent=2) + "\n")
    print(f"Integer oracle PASS: {len(results)} native programs, {report['native_calls']} full-width calls")


if __name__ == "__main__":
    main()
