#!/usr/bin/env python3
"""Execute the R169 inverse trigonometric, inverse hyperbolic and cube root functions.

The development oracle rounds 120-digit mpmath results to binary64. The
separate bit tables enforce zero signs, NaN quieting, quadrants and endpoints.
"""
import argparse
from contextlib import contextmanager
import ctypes as C
import json
import math
import mmap
from pathlib import Path
import random
import re
import struct
import subprocess
import tempfile

import mpmath as mp


ROOT = Path(__file__).resolve().parents[2]
SIGN = 1 << 63
ABS = SIGN - 1
QUIET = 1 << 51
INF = 0x7ff0000000000000
QNAN = INF | QUIET
ONE = 0x3ff0000000000000
PI = 0x400921fb54442d18
PI_2 = 0x3ff921fb54442d18
PI_4 = 0x3fe921fb54442d18
PI_3_4 = 0x4002d97c7f3321d2
OPS = {
    "atan": ("trig", 1, 2),
    "atan2": ("trig", 2, 3),
    "asin": ("trig", 1, 3),
    "acos": ("trig", 1, 3),
    "cbrt": ("roots", 1, 2),
    "asinh": ("hyperbolic", 1, 4),
    "acosh": ("hyperbolic", 1, 4),
    "atanh": ("hyperbolic", 1, 4),
}


def bits(value):
    return struct.unpack("<Q", struct.pack("<d", value))[0]


def value(raw):
    return struct.unpack("<d", struct.pack("<Q", raw))[0]


def ordered(raw):
    return raw ^ ((1 << 64) - 1) if raw & SIGN else raw | SIGN


@contextmanager
def compile_op(root, name, mode):
    module, nargs, _ = OPS[name]
    with tempfile.TemporaryDirectory(prefix=f"kru-r169-{name}-") as tmp:
        directory = Path(tmp)
        source, output = directory / "case.kru", directory / "case.elf"
        body = f"ret op::{name}(x)" if nargs == 1 else f"ret op::{name}(x,1u64)+1u64"
        source.write_text(
            f"use std::math::real160::{module} as op;\n"
            f"pub fn main(x:u64)->u64{{{body}}}\n"
        )
        result = subprocess.run([root / "kru", mode, source, output], capture_output=True, timeout=30)
        if result.returncode:
            raise AssertionError(f"{name} {mode}: {result.stderr.decode(errors='replace')}")
        code = output.read_bytes()
        assert code[:4] == b"\x7fELF" and code[0x204] == 0xe8, name
        offset = 0x209 + struct.unpack_from("<i", code, 0x205)[0]
        if nargs == 2:
            # The main adapter has one direct call and an addition after it.
            # Invoke that callee directly to pass both ABI argument registers.
            listing = subprocess.check_output([
                "objdump", "-D", "-b", "binary", "-m", "i386:x86-64",
                f"--start-address={offset}", f"--stop-address={offset+128}", output,
            ], text=True)
            call = re.search(r"\bcall\s+0x([0-9a-f]+)", listing)
            assert call, listing
            offset = int(call.group(1), 16)
        assert 0x200 <= offset < len(code), (name, offset)
        page = mmap.PAGESIZE
        size = (len(code) + page - 1) & -page
        with mmap.mmap(-1, size, prot=mmap.PROT_READ | mmap.PROT_WRITE) as image:
            image.write(code)
            address = C.addressof(C.c_char.from_buffer(image))
            protect = C.CDLL(None, use_errno=True).mprotect
            protect.argtypes = [C.c_void_p, C.c_size_t, C.c_int]
            if protect(address, size, mmap.PROT_READ | mmap.PROT_EXEC):
                raise OSError(C.get_errno(), "mprotect")
            function = C.CFUNCTYPE(C.c_uint64, *([C.c_uint64] * nargs))(address + offset)
            yield function, len(code)


def exact_cases(name):
    # Preserve the sign and payload of NaNs while setting the quiet bit.
    for raw in [INF | 1, SIGN | INF | 0x12345, QNAN | 0x12345, SIGN | QNAN | 5]:
        if name == "atan2":
            yield (raw, ONE), raw | QUIET
            yield (ONE, raw), raw | QUIET
        else:
            yield (raw,), raw | QUIET
    if name == "atan2":
        # Each row orders x as +0,-0,+1,-1,+inf,-inf. Rows cover both
        # signs of zero, finite y and infinity, including all four quadrants.
        xs = [0, SIGN, ONE, SIGN | ONE, INF, SIGN | INF]
        for y, expected in [
            (0, [0, PI, 0, PI, 0, PI]),
            (ONE, [PI_2, PI_2, PI_4, PI_3_4, 0, PI]),
            (INF, [PI_2, PI_2, PI_2, PI_2, PI_4, PI_3_4]),
        ]:
            for x, angle in zip(xs, expected):
                yield (y, x), angle
                yield (y | SIGN, x), angle | SIGN
        yield (1, ONE), 1
        yield (SIGN | 1, ONE), SIGN | 1
        # The smaller/larger ratio must avoid overflowing on finite pairs.
        yield (0x7fefffffffffffff, 1), PI_2
        yield (SIGN | 1, 0x7fefffffffffffff), SIGN
        return
    for sign in [0, SIGN]:
        yield (sign,), {"acos": PI_2, "acosh": QNAN}.get(name, sign)
        if name == "atan":
            yield (INF | sign,), PI_2 | sign
            yield (ONE | sign,), PI_4 | sign
            yield (1 | sign,), 1 | sign
        elif name == "cbrt":
            yield (INF | sign,), INF | sign
            for exponent in [-1074, -1023, -3, 0, 3, 1023]:
                yield (bits(math.ldexp(1.0, exponent)) | sign,), bits(math.ldexp(1.0, exponent // 3)) | sign
        elif name == "asinh":
            yield (INF | sign,), INF | sign
            yield (1 | sign,), 1 | sign
        elif name == "acosh":
            yield (INF | sign,), QNAN if sign else INF
            yield (ONE | sign,), QNAN if sign else 0
            yield (bits(math.nextafter(1.0, 0.0)) | sign,), QNAN
        elif name == "atanh":
            yield (INF | sign,), QNAN
            yield (ONE | sign,), INF | sign
            yield (bits(math.nextafter(1.0, math.inf)) | sign,), QNAN
            yield (1 | sign,), 1 | sign
        else:
            yield (INF | sign,), QNAN
            yield (bits(math.nextafter(1.0, math.inf)) | sign,), QNAN
            yield (ONE | sign,), ((PI if sign else 0) if name == "acos" else PI_2 | sign)
            if name == "asin":
                yield (1 | sign,), 1 | sign


def neighbors(center, count=8):
    yield center
    low = high = center
    for _ in range(count):
        low = math.nextafter(low, -math.inf)
        high = math.nextafter(high, math.inf)
        yield low
        yield high


def samples(name, count):
    rng = random.Random(169 + sum(map(ord, name)))

    def finite():
        return value(rng.randrange(INF) | (rng.getrandbits(1) << 63))

    if name in {"asin", "acos", "atanh"}:
        for _ in range(count):
            yield (rng.uniform(-1, 1),)
            yield (value(rng.randrange(ONE) | (rng.getrandbits(1) << 63)),)
        for center in [-1, -0.5, 0.5, 1]:
            for item in neighbors(center, 64):
                if abs(item) < 1 or name != "atanh" and abs(item) == 1:
                    yield (item,)
    elif name in {"asinh", "acosh"}:
        for _ in range(count):
            if name == "asinh":
                yield (finite(),)
                yield (rng.uniform(-10, 10),)
            else:
                yield (value(rng.randrange(ONE, INF)),)
                yield (rng.uniform(1, 10),)
        for center in [2**-28, 1, 2**28]:
            for item in neighbors(center, 64):
                if name == "asinh":
                    yield (item,)
                    yield (-item,)
                elif item >= 1:
                    yield (item,)
    elif name == "atan2":
        for _ in range(count):
            yield finite(), finite()
            exponent = rng.randrange(-1074, 1024)
            yield tuple(math.ldexp(rng.uniform(-1, 1), exponent) for _ in range(2))
        for k in range(52):
            y = value(1 << k)
            for x in [1.0, -1.0, 2.0, -2.0, y, -y]:
                yield y, x
                yield -y, x
    else:
        for _ in range(count):
            yield (finite(),)
        if name == "atan":
            for _ in range(count):
                yield (rng.uniform(-8, 8),)
            for center in [0.25, 0.75, 1.0, 1.5, 2.0, 4.0, 2**54]:
                for item in neighbors(center):
                    yield (item,)
                    yield (-item,)
        else:
            # Exponent thirds and the normal/subnormal seam; the cube root
            # must stay normal at every nonzero binary64 input magnitude.
            for exponent in range(-1074, 1024):
                x = math.ldexp(1.0, exponent)
                yield (x,)
                yield (-math.nextafter(x, math.inf),)


def rounded(name, args):
    if name == "atan2" and 0.0 in args:
        # The mpmath numbers have no negative zero. Preserve the correct
        # quadrants on the axes using the exact special-value table above.
        return bits(math.atan2(*args))
    a = mp.mpf(args[0])
    if name == "cbrt":
        root = mp.root(abs(a), 3)
        ref = -root if a < 0 else root
    else:
        ref = getattr(mp, name)(a, mp.mpf(args[1])) if name == "atan2" else getattr(mp, name)(a)
    return bits(float(ref))


def pack_inputs(name):
    for inputs, _ in exact_cases(name):
        yield inputs
    if name == "atan2":
        for y, x in [(0.5, 1.0), (1.0, 0.5), (2.0, 2.0), (value(1), 2.0)]:
            for sy in [1, -1]:
                for sx in [1, -1]:
                    yield bits(sy * y), bits(sx * x)
        return
    pivots = {
        "atan": [0.25, 0.75, 1.5, 4.0, 2**54],
        "asin": [0.5, 1.0],
        "acos": [0.5, 1.0],
        "cbrt": [2.0**-1022, 1.0, 2.0**1023],
        "asinh": [2**-28, 1.0, 2**28],
        "acosh": [1.0, 2**28],
        "atanh": [2**-28, 0.5, 1.0],
    }
    for pivot in pivots[name]:
        for x in neighbors(pivot, 1):
            yield (bits(x),)
            yield (bits(-x),)


def check_pack(directory, name, ident, native, inputs_to_check=None):
    count = 0
    if inputs_to_check is None:
        inputs_to_check = pack_inputs(name)
    for inputs in dict.fromkeys(inputs_to_check):
        result = subprocess.run(
            [directory / "loader.elf", directory / "math164.kpack", ident, *map(str, inputs)],
            capture_output=True, timeout=5,
        )
        assert result.returncode == 0, (name, inputs, result.stderr)
        assert result.stdout == struct.pack("<Q", native(*inputs)), (name, inputs, result.stdout.hex())
        count += 1
    return count


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=ROOT)
    parser.add_argument("--output", type=Path)
    parser.add_argument("--cases", type=int, default=5000)
    parser.add_argument("--modes", nargs="+", choices=["fast-build", "build"], default=["fast-build"])
    parser.add_argument("--ops", nargs="+", choices=OPS, default=list(OPS))
    parser.add_argument("--pack-sample", action="store_true",
                        help="check authenticated pack parity for exact cases and named boundaries")
    args = parser.parse_args()
    assert args.cases >= 0
    results = []
    mp.mp.dps = 120
    pack_dir = args.root.resolve() / "runtime/pack164"
    entries = {}
    if args.pack_sample:
        records = (pack_dir / "FUNCTIONS.tsv").read_text().splitlines()[1:]
        entries = {name: ident for ident, name, _ in (line.split("\t") for line in records)}
    for mode in args.modes:
        for name in args.ops:
            module, _, bound = OPS[name]
            with compile_op(args.root.resolve(), name, mode) as (native, size):
                exact = 0
                for inputs, wanted in exact_cases(name):
                    got = native(*inputs)
                    assert got == wanted, (mode, name, list(map(hex, inputs)), hex(got), hex(wanted))
                    exact += 1
                maximum = count = 0
                worst = None
                for inputs in samples(name, args.cases):
                    raw = tuple(map(bits, inputs))
                    got = native(*raw)
                    wanted = rounded(name, inputs)
                    assert (got & ABS) < INF, (mode, name, list(map(hex, raw)), hex(got))
                    distance = abs(ordered(got) - ordered(wanted))
                    if wanted & ABS == 0:
                        assert got == wanted, (mode, name, "zero classification", list(map(hex, raw)), hex(got), hex(wanted))
                    assert distance <= bound, (mode, name, distance, list(map(hex, raw)), hex(got), hex(wanted))
                    if distance > maximum:
                        maximum = distance
                        worst = {"inputs": list(map(hex, raw)), "actual": hex(got), "reference": hex(wanted)}
                    count += 1
                parity = 0
                if args.pack_sample:
                    full_name = f"math::real160::{module}::{name}"
                    ident = full_name if (pack_dir / "CATALOG-ID").is_file() else entries[full_name]
                    parity = check_pack(pack_dir, name, ident, native)
            results.append(dict(operation=name, mode=mode, exact_cases=exact, samples=count,
                                maximum_ulp=maximum, target_ulp=bound, worst=worst, elf_bytes=size,
                                pack_bit_parity_cases=parity))
            print(f"{mode} {name}: {exact} exact and {count} oracle checks, max {maximum} ULP", flush=True)
    if args.output:
        args.output.write_text(json.dumps({"oracle": "mpmath 120 decimal digits", "results": results}, indent=2) + "\n")


if __name__ == "__main__":
    main()
