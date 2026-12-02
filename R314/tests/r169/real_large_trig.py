#!/usr/bin/env python3
"""Compare trig on large binary64 inputs with a 390-digit oracle."""
import argparse
import json
from pathlib import Path
import random

import mpmath as mp

from real_extended import INF, OPS, QUIET, ROOT, SIGN, bits, check_pack, compile_op, ordered, value


def arguments(count):
    rng = random.Random(0x169F64)
    seam = bits(1_000_000.0)
    for raw in range(seam - 64, seam + 65):
        yield raw
        yield raw | SIGN
    # Cross each binary exponent and each possible limb shift.
    for exponent in range(20, 1024):
        edge = (exponent + 1023) << 52
        for raw in (edge - 1, edge, edge | ((1 << 52) - 1), edge | rng.getrandbits(52)):
            yield raw
            yield raw | SIGN
    # Exercise cancellation around rounded multiples of pi/2.
    for exponent in range(20, 1023, 7):
        n = (1 << exponent) | rng.getrandbits(exponent)
        raw = bits(float(n * mp.pi / 2))
        for v in range(raw - 2, raw + 3):
            yield v
            yield v | SIGN
    for _ in range(count):
        raw = rng.randrange(seam, INF)
        yield raw | (rng.getrandbits(1) << 63)


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--cases', type=int, default=6000)
    ap.add_argument('--mode', choices=('build', 'fast-build'), default='fast-build')
    ap.add_argument('--pack-sample', action='store_true')
    ap.add_argument('--output', type=Path)
    a = ap.parse_args()
    mp.mp.dps = 390
    results = []
    for name, bound in [('sin', 3), ('cos', 3), ('tan', 5)]:
        OPS[name] = ('trig', 1, bound)
        with compile_op(ROOT, name, a.mode) as (native, size):
            for raw, expected in ((INF, INF | QUIET), (SIGN | INF, INF | QUIET),
                                  (INF | 123, INF | QUIET | 123)):
                assert native(raw) == expected, (name, hex(raw), hex(native(raw)))
            maximum, worst, count = 0, None, 0
            for raw in arguments(a.cases):
                expected = bits(float(getattr(mp, name)(mp.mpf(value(raw)))))
                got = native(raw)
                distance = abs(ordered(got) - ordered(expected))
                assert distance <= bound, (name, distance, hex(raw), hex(got), hex(expected))
                if distance > maximum:
                    maximum, worst = distance, {'input': hex(raw), 'actual': hex(got), 'reference': hex(expected)}
                count += 1
            parity = 0
            if a.pack_sample:
                probes = [bits(x) for x in (1e6, 1e6+1, 1e30, 1e100, 1e200, 1e300)]
                probes += [INF - 1, INF, INF | 123]
                probes += [raw | SIGN for raw in probes]
                parity = check_pack(ROOT/'runtime/pack164', name, f'math::real160::trig::{name}',
                                    native, ((raw,) for raw in probes))
            results.append(dict(name=name, mode=a.mode, maximum_ulp=maximum, worst=worst,
                                samples=count, elf_bytes=size, pack_bit_parity_cases=parity))
            print(f'{name} {a.mode}: {count} oracle checks, max {maximum} ULP', flush=True)
    if a.output:
        a.output.write_text(json.dumps(dict(oracle='mpmath 390 decimal digits', results=results), indent=2)+'\n')


if __name__ == '__main__':
    main()
