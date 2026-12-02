#!/usr/bin/env python3
"""Check binary64 erf and erfc across branch seams and into the subnormal tail."""
import argparse
import json
import math
from pathlib import Path
import random

import mpmath as mp

from real_extended import ABS, INF, ONE, OPS, QUIET, ROOT, SIGN, bits, check_pack, compile_op, ordered, value


def arguments(count):
    rng = random.Random(0x169E4F)
    for center in (2**-1022, 2**-28, 0.25, 0.84375, 1.25, 1/0.35, 6.0, 26.0,
                   26.54, 27.0, 27.226, 27.25):
        for raw in range(bits(center) - 64, bits(center) + 65):
            yield raw
            yield raw | SIGN
    for exponent in range(1074):
        raw = bits(math.ldexp(1.0, -exponent - 1))
        yield raw
        yield raw | SIGN
    for _ in range(count):
        yield bits(rng.uniform(-28, 28))
        yield bits(rng.uniform(-1.25, 1.25))
        yield bits(rng.uniform(24, 27.25))
        yield rng.randrange(bits(2**-1022))


def exact(name):
    if name == 'erf':
        yield from ((0, 0), (SIGN, SIGN), (INF, ONE), (SIGN | INF, SIGN | ONE))
    else:
        yield from ((0, ONE), (SIGN, ONE), (INF, 0), (SIGN | INF, bits(2.0)))
    for raw in (INF | 123, SIGN | INF | QUIET | 456):
        yield raw, raw | QUIET


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--cases', type=int, default=4000)
    ap.add_argument('--mode', choices=('build', 'fast-build'), default='fast-build')
    ap.add_argument('--pack-sample', action='store_true')
    ap.add_argument('--output', type=Path)
    a = ap.parse_args()
    mp.mp.dps = 120
    results = []
    for name, bound in [('erf', 2), ('erfc', 5)]:
        OPS[name] = ('spec', 1, bound)
        with compile_op(ROOT, name, a.mode) as (native, size):
            for raw, expected in exact(name):
                assert native(raw) == expected, (name, hex(raw), hex(native(raw)), hex(expected))
            maximum, worst, count = 0, None, 0
            for raw in arguments(a.cases):
                expected = bits(float(getattr(mp, name)(mp.mpf(value(raw)))))
                got = native(raw)
                distance = abs(ordered(got) - ordered(expected))
                assert got & ABS <= bits(2.0), (name, hex(raw), hex(got))
                assert distance <= bound, (name, distance, hex(raw), hex(got), hex(expected))
                if distance > maximum:
                    maximum, worst = distance, {'input': hex(raw), 'actual': hex(got), 'reference': hex(expected)}
                count += 1
            parity = 0
            if a.pack_sample:
                probes = [raw for raw, _ in exact(name)] + [bits(x) for x in (0.5, 1.25, 2.86, 8.0, 26.5, 27.0, 27.25)]
                probes += [raw | SIGN for raw in probes]
                parity = check_pack(ROOT/'runtime/pack164', name, f'math::real160::spec::{name}',
                                    native, ((raw,) for raw in probes))
            results.append(dict(name=name, mode=a.mode, maximum_ulp=maximum, worst=worst,
                                samples=count, elf_bytes=size, pack_bit_parity_cases=parity))
            print(f'{name} {a.mode}: {count} oracle checks, max {maximum} ULP', flush=True)
    if a.output:
        a.output.write_text(json.dumps(dict(oracle='mpmath 120 decimal digits', results=results), indent=2)+'\n')


if __name__ == '__main__':
    main()
