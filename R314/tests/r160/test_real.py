#!/usr/bin/env python3
"""Independent development oracle for actual pure-Kru real160 executables.

Changing a classification branch, rounding tie, scaling boundary, polynomial,
or range reduction must fail these checks. Python math is the reference, never
a Python translation of the Kru algorithm. Failed generated sources are kept.
"""
import argparse
import json
import math
import random
import struct
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SIGN = 1 << 63
INF = 0x7ff0000000000000
QNAN = 0x7ff8000000000000
MASK = (1 << 64) - 1


def bits(x):
    return struct.unpack('<Q', struct.pack('<d', x))[0]


def value(x):
    return struct.unpack('<d', struct.pack('<Q', x))[0]


def key(x):
    return (x ^ MASK) if x & SIGN else x | SIGN


def literal(x, typ='u64'):
    return f'{x}{typ}'


def cases(seed, count):
    rng = random.Random(seed)
    result = []

    def add(module, name, args, expected, *, rtol=0., atol=0., integer=False,
            types=None):
        if types is None:
            types = ['u64'] * len(args)
        result.append(dict(module=module, name=name, args=args, types=types,
                           expected=expected, rtol=rtol, atol=atol,
                           integer=integer))

    def real(module, name, xs, reference, rtol=0., atol=0.):
        for x in xs:
            try:
                expected = reference(x)
            except ValueError:
                expected = math.nan
            except OverflowError:
                expected = math.inf
            add(module, name, [bits(x)], bits(expected), rtol=rtol, atol=atol)

    edges = [0, SIGN, 1, SIGN | 1, 0xfffffffffffff, 0x10000000000000,
             bits(.5), bits(-.5), bits(1.), bits(-1.), INF - 1, SIGN | (INF - 1),
             INF, SIGN | INF, QNAN, 0x7ff0000000000001, SIGN | QNAN | 123]
    raw = edges + [rng.getrandbits(64) for _ in range(count)]
    for u in raw:
        x = value(u)
        add('bits', 'abs', [u], u & ~SIGN, integer=True)
        add('bits', 'neg', [u], u ^ SIGN, integer=True)
        for name, expected in [('is_nan', math.isnan(x)), ('is_inf', math.isinf(x)),
                               ('is_finite', math.isfinite(x)), ('is_zero', x == 0),
                               ('signbit', bool(u & SIGN))]:
            add('bits', name, [u], int(expected), integer=True)
        add('bits', 'ordered_key', [u], key(u), integer=True)
        v = rng.choice(raw)
        add('bits', 'copysign', [u, v], (u & ~SIGN) | (v & SIGN), integer=True)
        y = value(v)
        for name in ('minimum', 'maximum'):
            if math.isnan(x) or math.isnan(y):
                expected = QNAN
            elif x == y == 0:
                expected = (u | v) if name == 'minimum' else (u & v)
            else:
                expected = bits((min if name == 'minimum' else max)(x, y))
            add('bits', name, [u, v], expected)
        for name, direction in [('next_up', math.inf), ('next_down', -math.inf)]:
            add('next', name, [u], bits(math.nextafter(x, direction)))
        add('next', 'next_after', [u, v], bits(math.nextafter(x, y)))

    rounds = [value(u) for u in raw] + [n + d for n in range(-7, 8)
                                      for d in (0., .25, .5, .75)]
    rounds += [math.nextafter(.5, 0.), math.nextafter(.5, 1.), 2.**52-.5,
               -(2.**52-.5), 2.**52, 2.**53]
    for name, oracle in [('trunc', math.trunc), ('floor', math.floor),
                         ('ceil', math.ceil), ('round_even', round),
                         ('round_away', lambda x: math.floor(abs(x)+.5)
                          * (-1 if x < 0 else 1))]:
        for x in rounds:
            if math.isfinite(x):
                # The half-away oracle uses exact integer ratios to avoid
                # introducing a binary64 addition before resolving the tie.
                if name == 'round_away':
                    a, b = abs(x).as_integer_ratio()
                    z = (2*a+b)//(2*b)
                    z = -z if x < 0 else z
                else:
                    z = oracle(x)
                expected = math.copysign(float(z), x) if z == 0 else float(z)
            else:
                expected = x
            add('round', name, [bits(x)], bits(expected))

    scalars = [0., -0., value(1), value(0xfffffffffffff), 2.**-1022,
               1., -1., value(INF-1), math.inf, -math.inf, math.nan]
    for x in scalars + [rng.uniform(-1e20, 1e20) for _ in range(count)]:
        for n in (-9223372036854775807, -4096, -1075, -1074, -1023, -1022,
                  -54, -1, 0, 1, 53, 1023, 1024, 4096, 9223372036854775807):
            try:
                expected = math.ldexp(x, n)
            except OverflowError:
                expected = math.copysign(math.inf, x)
            add('scaling', 'scalbn', [bits(x), n], bits(expected), types=['u64', 'i64'])
        expected = (-2147483648 if x == 0 else 2147483647 if not math.isfinite(x)
                    else math.frexp(abs(x))[1]-1)
        add('scaling', 'ilogb', [bits(x)], expected, integer=True)
    # Preserve the independently reviewed double-rounding reproducer. A
    # premature subnormal multiply followed by /2 rounds 1.49 minsubs to 2.
    for u in [4379705601621533655-1, 4379705601621533655,
              4379705601621533655+1, bits(1.5*2.**-51),
              bits(math.nextafter(1.5*2.**-51, 0.)),
              bits(math.nextafter(1.5*2.**-51, math.inf))]:
        for sign in (0, SIGN):
            add('scaling', 'scalbn', [u | sign, -1023],
                bits(math.ldexp(value(u | sign), -1023)), types=['u64', 'i64'])
    for n in [-(2**53), -4096, -1023, -1, 0, 1, 52, 1024, 4096, 2**53,
              -(2**53)-1, 2**53+1]:
        add('cvt', 'from_small', [n], bits(float(n)) if abs(n) <= 2**53 else QNAN,
            types=['i64'])
    for x in [-2.**53, -4096.5, -.75, -0., 0., .75, 4096.5, 2.**53,
              math.inf, math.nan]:
        add('cvt', 'to_small', [bits(x)],
            math.trunc(x) if math.isfinite(x) and abs(x) <= 2**53 else -(2**63),
            integer=True)

    positive = [value(u & ~SIGN) for u in raw]
    positive += [2.**e for e in (-1074, -1022, -1000, -99, -1, 0, 1, 99, 1000, 1023)]
    real('roots', 'sqrt', positive + [-1., -math.inf, -0.], math.sqrt, rtol=4e-16)
    for x, y in [(3., 4.), (value(1), value(1)), (value(INF-1), value(INF-1)),
                 (1e308, 1e308), (1e-300, 1e-300), (math.nan, math.inf),
                 (math.inf, math.nan), (math.nan, 1.), (-0., 0.)] + [
                     (rng.uniform(-1e200, 1e200), rng.uniform(-1e200, 1e200))
                     for _ in range(count)]:
        add('roots', 'hypot', [bits(x), bits(y)], bits(math.hypot(x, y)), rtol=8e-16)
    ex = [-math.inf, -1000., -745.2, -745., -744., -710., -709., -100.,
          -1., -1e-8, -1e-16, -0., 0., 1e-16, 1e-8, 1., 20., 100.,
          709., 709.782712893384, 710., math.inf, math.nan]
    ex += [rng.uniform(-745., 709.7) for _ in range(count)]
    real('exp', 'exp', ex, math.exp, rtol=3e-13, atol=value(1))
    real('exp', 'expm1', ex, math.expm1, rtol=3e-13, atol=value(1))
    logs = positive + [0., -0., -1., -math.inf, math.nan]
    for name, ref in [('log', math.log), ('log2', math.log2), ('log10', math.log10)]:
        for x in logs:
            expected = -math.inf if x == 0 else math.nan if x < 0 else ref(x)
            add('log', name, [bits(x)], bits(expected), rtol=3e-15, atol=2e-15)
    lp = [-1., -1.00001, -1e-2, -1e-8, -1e-16, -value(1), -0., 0., value(1),
          1e-16, 1e-8, 1., 1e308, math.inf, math.nan]
    lp += [rng.uniform(-.999999, 1e4) for _ in range(count)]
    for x in lp:
        expected = -math.inf if x == -1 else math.nan if x < -1 else math.log1p(x)
        add('log', 'log1p', [bits(x)], bits(expected), rtol=3e-15, atol=value(1))

    for x, n in [(0., -3), (-0., -3), (-0., 3), (-2., 9), (-2., -9),
                 (1.5, 40), (math.nan, 0), (math.inf, -2), (-math.inf, 3)] + [
                     (rng.uniform(-3, 3), rng.randint(-30, 30)) for _ in range(count)]:
        try:
            expected = x**n
        except ZeroDivisionError:
            expected = math.copysign(math.inf, x if n & 1 else 1.)
        add('ipow', 'powi', [bits(x), n], bits(expected), rtol=2e-14,
            types=['u64', 'i64'])
    for x, y in [(2., .5), (.5, -4.5), (1e-100, .5), (1., math.nan),
                 (math.nan, 0.), (0., 3.), (0., -3.), (-2., .5)] + [
                     (10**rng.uniform(-5, 5), rng.uniform(-5, 5)) for _ in range(count)]:
        try:
            expected = math.pow(x, y)
        except ValueError:
            expected = math.inf if x == 0 and y < 0 else math.nan
        add('power', 'pow', [bits(x), bits(y)], bits(expected), rtol=4e-12, atol=value(1))
    angles = [-1e6, -math.pi, -math.pi/2, -.5, -0., 0., .5, math.pi/2,
              math.pi, 1e6, -1000001., 1000001., math.inf, math.nan]
    angles += [rng.uniform(-1e6, 1e6) for _ in range(count)]
    for name, ref in [('sin', math.sin), ('cos', math.cos), ('tan', math.tan)]:
        xs = angles if name != 'tan' else [x for x in angles if not math.isfinite(x)
                                          or abs(math.cos(x)) >= 1e-6]
        real('trig', name, xs, ref, rtol=3e-10 if name == 'tan' else 0.,
             atol=3e-14 if name != 'tan' else 3e-10)
    hxs = [-math.inf, -711., -710., -20., -1., -1e-12, -0., 0., 1e-12,
           1., 20., 710., 711., math.inf, math.nan]
    hxs += [rng.uniform(-710., 710.) for _ in range(count)]
    for name in ('sinh', 'cosh', 'tanh'):
        ref = getattr(math, name)
        for x in hxs:
            try:
                expected = ref(x)
            except OverflowError:
                expected = math.inf if name == 'cosh' else math.copysign(math.inf, x)
            add('hyperbolic', name, [bits(x)], bits(expected), rtol=4e-13, atol=value(1))
    sxs = [-math.inf, -10., -5., -2., -1., -1e-9, -0., 0., 1e-9,
           1., 2., 5., 10., math.inf, math.nan]
    sxs += [rng.uniform(-8, 8) for _ in range(count)]
    for name, ref in [('erf', math.erf), ('erfc', math.erfc),
                      ('normal_cdf', lambda x: .5*math.erfc(-x/math.sqrt(2))),
                      ('normal_pdf', lambda x: math.exp(-x*x/2)/math.sqrt(2*math.pi))]:
        real('spec', name, sxs, ref, rtol=5e-13 if name == 'normal_pdf' else 0.,
             atol=2e-7 if name != 'normal_pdf' else value(1))
    for a, b, t in [(1., 3., .25), (-1e308, 1e308, .5), (1e308, -1e308, .25),
                    (2., 4., 0.), (2., 4., 1.), (2., 4., -1.),
                    (math.nan, 4., .5), (1., math.inf, .5)]:
        expected = a*(1-t)+b*t if all(map(math.isfinite, (a, b, t))) and 0 <= t <= 1 else math.nan
        add('mix', 'lerp', [bits(a), bits(b), bits(t)], bits(expected), rtol=5e-16)
    for x in [-2., -0., 0., .25, .5, 1., 2., math.nan]:
        z = min(1., max(0., x)) if not math.isnan(x) else math.nan
        add('mix', 'clamp', [bits(x), bits(0.), bits(1.)], bits(z))
        add('mix', 'smoothstep', [bits(x)], bits(z*z*(3-2*z)))
    for x, a, b in [(2., 1., 3.), (0., -1e308, 1e308), (.5, 0., 1.),
                    (2., 1., 1.), (math.nan, 0., 1.)]:
        expected = ((x-a)/(b-a) if math.isfinite(b-a) else
                    (x/2-a/2)/(b/2-a/2)) if a != b else math.nan
        add('mix', 'inverse_lerp', [bits(x), bits(a), bits(b)], bits(expected), rtol=6e-16)
    return result


def expected_check(case, call, index):
    e = case['expected']
    if case['integer']:
        typ = 'i64' if e < 0 or case['name'] in ('ilogb', 'to_small') else 'u64'
        return f'if {call} != {literal(e, typ)} {{ret {index}i32}}'
    x = value(e)
    if math.isnan(x):
        return f'if ({call} & 9221120237041090560u64) != 9221120237041090560u64 {{ret {index}i32}}'
    if (not case['rtol'] and not case['atol']) or not math.isfinite(x):
        return f'if {call} != {e}u64 {{ret {index}i32}}'
    tolerance = abs(x)*case['rtol']+case['atol']
    lo, hi = bits(x-tolerance), bits(x+tolerance)
    return (f'let k{index} := checked_key({call});'
            f'if k{index} < {key(lo)}u64 {{ret {index}i32}}'
            f'if k{index} > {key(hi)}u64 {{ret {index}i32}}')


def source(batch):
    module = batch[0]['module']
    checks = []
    for i, c in enumerate(batch, 1):
        call = (f'math::real160::{module}::{c["name"]}('
                + ','.join(literal(a, t) for a, t in zip(c['args'], c['types'])) + ')')
        checks.append(expected_check(c, call, i))
    return (f'use std::math::real160::{module} as lib;\n'
            'fn checked_key(x:u64)->u64{if (x & 9223372036854775808u64) != 0u64'
            '{ret x ^ 18446744073709551615u64}ret x | 9223372036854775808u64}\n'
            'pub fn main()->i32{' + '\n'.join(checks) + 'ret 0}\n')


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--cases', type=int, default=48, help='random cases per numerical family')
    ap.add_argument('--seed', type=int, default=1600160)
    ap.add_argument('--modes', nargs='+', choices=['fast-build', 'build'], default=['fast-build', 'build'])
    ap.add_argument('--modules', nargs='*')
    ap.add_argument('--output', type=Path, default=ROOT/'evidence/r160/real/results.json')
    args = ap.parse_args()
    all_cases = cases(args.seed, args.cases)
    if args.modules:
        all_cases = [c for c in all_cases if c['module'] in args.modules]
    all_cases.sort(key=lambda c: c['module'])
    failures, passed, builds, sizes = [], 0, 0, {}
    with tempfile.TemporaryDirectory(prefix='kru-r160-real-') as temp:
        work = Path(temp)
        batches = []
        # Small batches leave room for the fixed compiler IR budget.
        for c in all_cases:
            if not batches or batches[-1][0]['module'] != c['module'] or len(batches[-1]) == (1 if c['module'] in ('power', 'hyperbolic', 'spec', 'mix') else 3):
                batches.append([])
            batches[-1].append(c)
        for index, batch in enumerate(batches):
            src, exe = work/'case.kru', work/'case.elf'
            code = source(batch)
            src.write_text(code)
            good = True
            for mode in args.modes:
                p = subprocess.run([str(ROOT/'kru'), mode, str(src), str(exe)], capture_output=True, timeout=20)
                builds += 1
                if p.returncode:
                    fail = dict(phase='compile', mode=mode, batch=index,
                                stderr=p.stderr.decode(errors='replace'), cases=batch)
                    failures.append(fail)
                    good = False
                    break
                sizes.setdefault(batch[0]['module'], []).append(exe.stat().st_size)
                p = subprocess.run([str(exe)], capture_output=True, timeout=8)
                if p.returncode or p.stdout or p.stderr:
                    failures.append(dict(phase='execute', mode=mode, batch=index,
                                         returncode=p.returncode, stderr=p.stderr.decode(errors='replace'),
                                         failed_case=batch[p.returncode-1] if 0 < p.returncode <= len(batch) else None,
                                         cases=batch))
                    good = False
                    break
            if good:
                passed += len(batch)
            else:
                repro = args.output.parent/'reproducers'
                repro.mkdir(parents=True, exist_ok=True)
                (repro/f'batch-{index}.kru').write_text(code)
                (repro/f'batch-{index}.json').write_text(json.dumps(failures[-1], indent=2)+'\n')
                # Keep a missing-module run concise, and make all red evidence inspectable.
                if failures[-1]['phase'] == 'compile':
                    break
    evidence = dict(seed=args.seed, cases=len(all_cases), passed=passed, builds=builds,
                    api_count=len({(c['module'], c['name']) for c in all_cases}),
                    modes=args.modes, failures=failures,
                    elf_bytes={k: dict(min=min(v), max=max(v)) for k, v in sizes.items()},
                    oracle='Python standard-library math / exact bit and integer expectations',
                    note='Actual compiled Kru executables; finite comparisons use independently computed intervals.')
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(evidence, indent=2)+'\n')
    print(f'R160 REAL: {passed}/{len(all_cases)} cases; {builds} actual builds; {len(failures)} failures')
    for fail in failures[:8]:
        print(json.dumps(fail))
    if failures:
        raise SystemExit(1)


if __name__ == '__main__':
    main()
