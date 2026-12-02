#!/usr/bin/env python3
"""Developer-only paired native runtime and CLI latency measurements.

The C harness repeats calls inside native code; no host tool is used by Kru.
Results compare frozen R81 with R82, not the broader Clang performance gate.
"""
from pathlib import Path
import argparse
import ctypes as C
import hashlib
import json
import platform
import random
import statistics
import subprocess
import sys
import tempfile
import time

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT/'tests/r82'))
from cfg_oracle import OLD, NEW, FRONT, MACHINE, stage, source, load


def ci(values, rng):
    boot = sorted(statistics.median(rng.choices(values, k=len(values))) for _ in range(2000))
    return [boot[49], boot[1949]]


def summary(samples, rng):
    ratios = [b/a for a, b in zip(samples['R81'], samples['R82'])]
    return {'samples': samples, 'median': {k: statistics.median(v) for k, v in samples.items()},
            'median_95pct_bootstrap': {k: ci(v, rng) for k, v in samples.items()},
            'paired_R82_over_R81_median': statistics.median(ratios),
            'paired_ratio_95pct_bootstrap': ci(ratios, rng)}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--baseline', required=True, type=Path, help='R81 release root')
    ap.add_argument('--trials', type=int, default=31)
    ap.add_argument('--json', type=Path, default=ROOT/'docs/verification/r82/performance.json')
    args = ap.parse_args()
    assert args.trials >= 10
    rng = random.Random(820182)
    result = {'revision': 'R82', 'seed': 820182, 'trials': args.trials,
              'method': '2 warmups, interleaved shuffled pairs, median with percentile bootstrap 95% intervals, 2000 resamples',
              'scope': 'warm shared-host observations; R81/R82 only, not Clang or the 2x branch gate',
              'host': platform.platform(), 'cpu': next(l.split(':', 1)[1].strip() for l in Path('/proc/cpuinfo').read_text().splitlines() if l.startswith('model name')),
              'ssa_sha256': {k: hashlib.sha256(p.read_bytes()).hexdigest() for k, p in [('R81', OLD), ('R82', NEW)]},
              'runtime_unit': 'nanoseconds per call including native indirect-call harness',
              'runtime': [], 'cli_unit': 'milliseconds per complete warm fast-build, execution check excluded', 'cli': []}
    with tempfile.TemporaryDirectory(prefix='kru-r82-bench-') as td:
        work = Path(td)
        harness = work/'repeat.c'
        harness.write_text('#include <stdint.h>\n'
                           'typedef uint64_t (*F)(int32_t,uint64_t);\n'
                           'uint64_t repeat(F f,int32_t c,uint64_t x,uint64_t n) {\n'
                           'uint64_t sum=0;for(uint64_t i=0;i<n;i++)sum+=f(c,x+i);return sum;}\n')
        subprocess.run(['cc', '-O2', '-shared', '-fPIC', str(harness), '-o', str(work/'repeat.so')], check=True)
        result['harness_source'] = harness.read_text()
        result['harness_cc'] = subprocess.run(['cc', '--version'], capture_output=True, text=True, check=True).stdout.splitlines()[0]
        lib = C.CDLL(str(work/'repeat.so'))
        repeat = lib.repeat
        repeat.argtypes = [C.c_void_p, C.c_int32, C.c_uint64, C.c_uint64]
        repeat.restype = C.c_uint64
        for kind in ('dominating', 'join_one', 'stable_loop', 'conflicting', 'changing_loop'):
            text, calc = source('u64', kind)
            hir = stage(FRONT, text.encode(), '--typed')
            images = {r: stage(MACHINE, stage(p, stage(p, hir))) for r, p in [('R81', OLD), ('R82', NEW)]}
            mapped = {r: load(v, 'u64') for r, v in images.items()}
            c, x, n = 257, 41, 1024
            # Calibrate the faster member to >=30ms; keep each sample bounded.
            while True:
                durations = []
                for _, fn in mapped.values():
                    start = time.perf_counter_ns();repeat(fn, c, x, n)
                    durations.append(time.perf_counter_ns()-start)
                if min(durations) >= 30_000_000:break
                n *= 2
                assert n <= 1 << 26, 'calibration exceeded bound'
            expected = sum(calc(c, x+i) for i in range(n)) & ((1 << 64)-1)
            samples = {r: [] for r in mapped}
            for trial in range(args.trials+2):
                order = list(mapped);rng.shuffle(order)
                for revision in order:
                    start = time.perf_counter_ns()
                    checksum = repeat(mapped[revision][1], c, x, n)
                    ns = time.perf_counter_ns()-start
                    assert checksum == expected, (kind, revision, checksum, expected)
                    if trial >= 2:samples[revision].append(ns/n)
            row = {'kind': kind, 'calls_per_sample': n, 'input_c': c, 'input_x': x, 'checksum': expected,
                   'elf_bytes': {r: len(v) for r, v in images.items()}, **summary(samples, rng)}
            result['runtime'].append(row)
            print('runtime', kind, row['median'], 'ratio', row['paired_R82_over_R81_median'], flush=True)
            mapped.clear()
        drivers = {'R81': args.baseline.resolve()/'kru', 'R82': ROOT/'kru'}
        result['driver_sha256'] = {r: hashlib.sha256(p.read_bytes()).hexdigest() for r, p in drivers.items()}
        for name in ('01_mixed_integers.kru', '04_control_flow.kru', '08_function_composition.kru', '12_cfg_integer_facts.kru'):
            samples = {r: [] for r in drivers}
            checksums = {}
            for trial in range(args.trials+2):
                order = list(drivers);rng.shuffle(order)
                for revision in order:
                    out = work/'program'
                    start = time.perf_counter_ns()
                    cp = subprocess.run([drivers[revision], 'fast-build', ROOT/'examples/showcase'/name, out], capture_output=True, timeout=20)
                    elapsed = (time.perf_counter_ns()-start)/1e6
                    assert cp.returncode == 0, cp.stderr
                    cp = subprocess.run([out], capture_output=True, timeout=5)
                    assert cp.returncode == 0, (revision, name, cp.stderr)
                    sha = hashlib.sha256(out.read_bytes()).hexdigest()
                    if revision in checksums:assert checksums[revision] == sha, 'nondeterministic output'
                    checksums[revision] = sha
                    if trial >= 2:samples[revision].append(elapsed)
            row = {'source': name, 'elf_sha256': checksums, **summary(samples, rng)}
            result['cli'].append(row)
            print('cli', name, row['median'], flush=True)
    args.json.parent.mkdir(parents=True, exist_ok=True)
    args.json.write_text(json.dumps(result, indent=2)+'\n')


if __name__ == '__main__':main()
