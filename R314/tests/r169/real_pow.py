#!/usr/bin/env python3
"""Exercise pow_full in native Kru code against a high precision oracle."""
import argparse
from contextlib import contextmanager
import ctypes as C
import json
import math
import mmap
import os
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


def bits(x):
    return struct.unpack('<Q', struct.pack('<d', x))[0]


def value(x):
    return struct.unpack('<d', struct.pack('<Q', x))[0]


@contextmanager
def native_pow(root, mode, explicit=False):
    with tempfile.TemporaryDirectory(prefix='kru-r169-pow-') as temp:
        source, elf = Path(temp) / 'pow.kru', Path(temp) / 'pow.elf'
        # The adapter cannot tail-call. Its direct call targets the tested Kru
        # function, which receives the two raw u64 arguments in RDI and RSI.
        source.write_text('use std::math::real160::power as p;\n'
                          'pub fn main(x:u64)->u64{ret p::pow_full(x,1u64)+1u64}\n')
        env = os.environ.copy()
        if explicit:
            env.update(KRU_FUSED='0', KRU_STAGE_FLOW='files')
        p = subprocess.run([root / 'kru', mode, source, elf], env=env,
                           capture_output=True, timeout=30)
        assert p.returncode == 0, (mode, explicit, p.stderr.decode())
        code = elf.read_bytes()
        assert code[:4] == b'\x7fELF' and code[0x204] == 0xe8
        entry = 0x209 + struct.unpack_from('<i', code, 0x205)[0]
        listing = subprocess.check_output([
            'objdump', '-D', '-b', 'binary', '-m', 'i386:x86-64',
            f'--start-address={entry}', f'--stop-address={entry+128}', elf,
        ], text=True)
        call = re.search(r'\bcall\s+0x([0-9a-f]+)', listing)
        assert call, listing
        offset = int(call.group(1), 16)
        assert 0x200 <= offset < len(code)
        size = (len(code) + mmap.PAGESIZE - 1) & -mmap.PAGESIZE
        with mmap.mmap(-1, size, prot=mmap.PROT_READ | mmap.PROT_WRITE) as image:
            image.write(code)
            address = C.addressof(C.c_char.from_buffer(image))
            protect = C.CDLL(None, use_errno=True).mprotect
            protect.argtypes = [C.c_void_p, C.c_size_t, C.c_int]
            if protect(address, size, mmap.PROT_READ | mmap.PROT_EXEC):
                raise OSError(C.get_errno(), 'mprotect')
            native = C.CFUNCTYPE(C.c_uint64, C.c_uint64, C.c_uint64)(address + offset)
            yield native, len(code)


def exact_cases():
    for nan in [INF | 1, SIGN | INF | 7, QNAN | 11, SIGN | QNAN | 123]:
        for zero in [0, SIGN]:
            yield nan, zero, ONE
        yield ONE, nan, ONE
        yield nan, ONE, nan | QUIET
        yield nan, INF, nan | QUIET
        yield INF, nan, nan | QUIET
        yield SIGN | ONE, nan, nan | QUIET
    for x in [0, SIGN, ONE, SIGN | ONE, INF, SIGN | INF, bits(0.75), bits(-1.5)]:
        for zero in [0, SIGN]:
            yield x, zero, ONE
    for y in [ONE, SIGN | ONE, INF, SIGN | INF, 1, SIGN | 1, bits(2.**63)]:
        yield ONE, y, ONE
    for x in [0, SIGN, INF, SIGN | INF]:
        for sign in [0, SIGN]:
            for m in [0.5, 1.0, 2.0, 3.0, 2.**52 - 1, 2.**52 + 1, 2.**53 - 1, 2.**53, 2.**53 + 2]:
                y = bits(m) | sign
                odd = m.is_integer() if isinstance(m, float) else True
                odd = odd and (int(m) & 1) != 0
                want = (INF if bool(x & ABS) != bool(sign) else 0) | (x & SIGN if odd else 0)
                yield x, y, want
    for x in [0, SIGN, bits(.5), bits(-.5), ONE, SIGN | ONE, bits(2.), bits(-2.), INF, SIGN | INF]:
        a = x & ABS
        for y in [INF, SIGN | INF]:
            want = ONE if a == ONE else INF if (a > ONE) != bool(y & SIGN) else 0
            yield x, y, want
    for y in [bits(0.5), bits(-1.5), bits(2.**52 - 0.5), 1, SIGN | 1]:
        yield bits(-2.), y, QNAN
    for m in [2.**52 + 1, 2.**53 - 1, 2.**53, 2.**53 + 2, 2.**63]:
        for sign in [0, SIGN]:
            yield SIGN | ONE, bits(m) | sign, ONE | (SIGN if int(m) & 1 else 0)
    for exponent in range(-1076, 1025):
        want = 0 if exponent < -1074 else INF if exponent > 1023 else bits(math.ldexp(1.0, exponent))
        yield bits(2.), bits(float(exponent)), want
        yield bits(-2.), bits(float(exponent)), want | (SIGN if exponent & 1 else 0)
    for x in [1, 2, (1 << 52) - 1, 1 << 52, INF - 1]:
        yield x, ONE, x


def samples(count):
    rng = random.Random(169160)
    for _ in range(count):
        # Distributed finite bases and targeted products throughout the exp range.
        x = value(rng.randrange(1, INF))
        y = rng.uniform(-750.0, 720.0) / math.log(x)
        yield x, y
        yield x, value(rng.randrange(INF) | (rng.getrandbits(1) << 63))
        yield rng.uniform(.5, 2.0), rng.uniform(-1000.0, 1000.0)
        yield -value(rng.randrange(1, INF)), float(rng.randrange(-1000, 1001))
    for k in [1, 2, 3, 4, 7, 31, 1024, 1 << 20, 1 << 40]:
        for x in [value(ONE - k), value(ONE + k)]:
            for target in [-1075 * math.log(2), -1074 * math.log(2), -1022 * math.log(2),
                           -100.0, -1.0, -2**-54, 2**-53, 1.0, 100.0, 1024 * math.log(2)]:
                y = target / math.log(x)
                yield x, y
                yield x, math.nextafter(y, -math.inf)
                yield x, math.nextafter(y, math.inf)
    for center in [math.sqrt(2), 1/math.sqrt(2), 2.0, value(1 << 52), value(1), value(INF - 1)]:
        for x in [math.nextafter(center, 0), center, math.nextafter(center, math.inf)]:
            if not 0 < x < math.inf:
                continue
            for target in [-1075 * math.log(2), -1022 * math.log(2), 1024 * math.log(2)]:
                y = target / math.log(x)
                for delta in [y, math.nextafter(y, -math.inf), math.nextafter(y, math.inf)]:
                    yield x, delta


def oracle(x, y):
    sign = SIGN if x < 0 and int(y) & 1 else 0
    z = mp.power(abs(mp.mpf(x)), mp.mpf(y))
    if z >= mp.mpf(2)**1024:
        return sign | INF
    if z < mp.mpf(2)**-1022:
        # Explicit rounding in units of the minimum subnormal avoids the
        # intermediate 53-bit rounding of some mpf-to-float conversions.
        return sign | int(mp.nint(mp.ldexp(z, 1074)))
    return sign | bits(float(z))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--root', type=Path, default=ROOT)
    parser.add_argument('--output', type=Path)
    parser.add_argument('--cases', type=int, default=3000)
    parser.add_argument('--modes', nargs='+', choices=['fast-build', 'build', 'explicit'],
                        default=['fast-build', 'build', 'explicit'])
    args = parser.parse_args()
    mp.mp.dps = 120
    cases = [(bits(x), bits(y), oracle(x, y)) for x, y in samples(args.cases)]
    results = []
    for mode in args.modes:
        explicit = mode == 'explicit'
        with native_pow(args.root.resolve(), 'fast-build' if explicit else mode, explicit) as (native, size):
            exact = 0
            for x, y, want in exact_cases():
                got = native(x, y)
                assert got == want, (mode, 'exact', hex(x), hex(y), hex(got), hex(want))
                exact += 1
            maximum = 0
            worst = None
            for x, y, want in cases:
                got = native(x, y)
                distance = abs(got - want)
                if (want & ABS) in [0, INF]:
                    assert got == want, (mode, 'classification', hex(x), hex(y), hex(got), hex(want))
                assert (got & ABS) <= INF and distance <= 3, (mode, distance, hex(x), hex(y), hex(got), hex(want))
                if distance > maximum:
                    maximum = distance
                    worst = dict(x=hex(x), y=hex(y), actual=hex(got), reference=hex(want))
            row = dict(mode=mode, exact_cases=exact, samples=len(cases), max_ulp=maximum, worst=worst, elf_bytes=size)
            results.append(row)
            print(json.dumps(row), flush=True)
    if args.output:
        args.output.write_text(json.dumps(dict(oracle='mpmath 120 decimal digits', results=results), indent=2)+'\n')


if __name__ == '__main__':
    main()
