#!/usr/bin/env python3
"""Offline preallocated-array timings. Development benchmark, NOT a C parity claim."""
import ctypes as C
import json, statistics, time
from pathlib import Path
import numpy as np
ROOT=Path(__file__).resolve().parents[2]
lib=C.CDLL(str(ROOT/'build/libkru_numeric42.so'))
vp=C.c_void_p; N=C.c_size_t
lib.kru_numeric42_detect.restype=C.c_int
lib.kru_numeric42_force.argtypes=[C.c_int];lib.kru_numeric42_force.restype=C.c_int
for nm in ['kru_f64_add','kru_f64_mul']:
    getattr(lib,nm).argtypes=[vp,vp,vp,N]
lib.kru_f64_axpy.argtypes=[vp,vp,vp,N,C.c_double]
lib.kru_f64_sum.argtypes=[vp,N];lib.kru_f64_sum.restype=C.c_double
lib.kru_f64_dot.argtypes=[vp,vp,N];lib.kru_f64_dot.restype=C.c_double
modes=['SSE2']+(['AVX2'] if lib.kru_numeric42_detect()>=1 else [])+(['AVX512'] if lib.kru_numeric42_detect()>=2 else [])
results={"cpu_modes":modes,"benchmarks":[],"notes":"Seven timed calls each, preallocated NumPy arrays. Python wrapper timer, no file I/O; kernel called through SysV ABI. Times vary with load and cache. May be memory-bound."}
for n in [262144, 2097152, 8388608]:
    rng=np.random.default_rng(42)
    a=rng.random(n);b=rng.random(n);out=np.empty_like(a)
    jobs={
        'add':lambda:lib.kru_f64_add(out.ctypes.data,a.ctypes.data,b.ctypes.data,n),
        'mul':lambda:lib.kru_f64_mul(out.ctypes.data,a.ctypes.data,b.ctypes.data,n),
        'axpy':lambda:lib.kru_f64_axpy(out.ctypes.data,a.ctypes.data,b.ctypes.data,n,1.125),
        'sum':lambda:lib.kru_f64_sum(a.ctypes.data,n),
        'dot':lambda:lib.kru_f64_dot(a.ctypes.data,b.ctypes.data,n),
    }
    for job,fn in jobs.items():
        # Warm modes and switch mode per trial to reduce thermal/time skew.
        for mode in modes:
            lib.kru_numeric42_force(modes.index(mode));fn()
        measurements={m:[] for m in modes}
        for trial in range(7):
            for mode in (modes if trial%2==0 else list(reversed(modes))):
                lib.kru_numeric42_force(modes.index(mode))
                t0=time.perf_counter_ns();fn();measurements[mode].append((time.perf_counter_ns()-t0)/1e6)
        medians={mode:round(statistics.median(xs),3) for mode,xs in measurements.items()}
        results['benchmarks'].append({'n':n,'bytes_touched':n*8*(3 if job in ('add','mul','axpy') else (2 if job=='dot' else 1)), 'operation':job,'ms_median':medians})
        print(f'n={n:>8} {job:<5} '+ ' '.join(f'{m}={medians[m]:.3f}ms' for m in modes),flush=True)
lib.kru_numeric42_force(-1)
outfile=ROOT/'evidence/r42/dispatch_benchmark.json';outfile.parent.mkdir(parents=True,exist_ok=True)
outfile.write_text(json.dumps(results,indent=2)+'\n')
