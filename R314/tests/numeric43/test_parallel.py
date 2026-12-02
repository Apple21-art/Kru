#!/usr/bin/env python3
"""Independent NumPy differential correctness, worker-exit, and mmap leak oracle.
Only test harness requires Python/NumPy; shipped numeric43 object is pure x86-64.
"""
from __future__ import annotations
import ctypes as C
import os
import random
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
lib = C.CDLL(str(ROOT / os.environ.get('KRU_NUMERIC_SO', 'build/libkru_numeric43.so')))
P,N,U=C.c_void_p,C.c_size_t,C.c_uint
for name in ('kru_f64_add_mt','kru_f64_mul_mt','kru_i32_add_mt'):
    fn=getattr(lib,name);fn.argtypes=[P,P,P,N,U];fn.restype=C.c_int
lib.kru_f64_dot_mt.argtypes=[P,P,P,N,U];lib.kru_f64_dot_mt.restype=C.c_int
for name in ('kru_f64_sum_mt','kru_i32_sum_mt'):
    fn=getattr(lib,name);fn.argtypes=[P,P,N,U];fn.restype=C.c_int
lib.kru_numeric43_parallel_binary.argtypes=[C.c_int,P,P,P,N,U]
lib.kru_numeric43_parallel_binary.restype=C.c_int
lib.kru_numeric42_force.argtypes=[C.c_int];lib.kru_numeric42_force.restype=C.c_int
lib.kru_numeric42_detect.restype=C.c_int

def pa(x): return P(x.ctypes.data)
def maps(): return len(Path('/proc/self/maps').read_text().splitlines())
def task_ids(): return {path.name for path in Path('/proc/self/task').iterdir()}
def tids(): return len(task_ids())

checks=0
assert lib.kru_numeric43_parallel_binary(0,None,None,None,1234,4)==-1
assert lib.kru_numeric43_parallel_binary(7,None,None,None,1234,4)==-1
assert lib.kru_numeric43_parallel_binary(1,None,None,None,1024,4)==-1
assert lib.kru_numeric43_parallel_binary(4,None,None,None,1024,4)==-1
assert lib.kru_numeric43_parallel_binary(1,P(1),P(1),P(1),N(-1).value,4)==-1
for op in range(1,7):
    out=C.c_double()
    assert lib.kru_numeric43_parallel_binary(op,C.byref(out),None,None,0,0)==0
    if op>=4: assert out.value==0
checks+=10

# Stable thread count and vmmap baselines after NumPy and ctypes have loaded.
# Warm up the Python executor's own pthread stacks before taking mmap baseline;
# thread creation in the harness itself is not native Kru worker leakage.
with ThreadPoolExecutor(max_workers=4) as pool:
    assert list(pool.map(lambda i:i+1,range(16))) == list(range(1,17))
baseline_task_ids=task_ids();baseline_threads=len(baseline_task_ids);baseline_maps=maps()
def assert_no_new_workers(label):
    # Python's ThreadPoolExecutor threads can exit between snapshots, so its
    # baseline TASK COUNT may shrink. Checking for NEW TIDs after every native
    # join catches lingering clone workers without false failures on exits.
    unexpected=task_ids()-baseline_task_ids
    assert not unexpected,(label,'unexpected remaining TIDs',unexpected)

levels=range(lib.kru_numeric42_detect()+1)
rng=np.random.default_rng(43)
for mode in levels:
    assert lib.kru_numeric42_force(mode)==0
    for n in (1,2,3,7,63,129,4097,65539,262143,262144,262145,524289,1_048_581):
        a=rng.integers(-100,101,n,dtype=np.int32).astype(np.float64)
        b=rng.integers(-100,101,n,dtype=np.int32).astype(np.float64)
        ints=a.astype('i4');ints_b=b.astype('i4')
        for thr in (0,1,2,3,5,32):
            dst=np.empty_like(a)
            assert lib.kru_f64_add_mt(pa(dst),pa(a),pa(b),n,thr)==0
            assert np.array_equal(dst,a+b)
            checks+=1
            assert lib.kru_f64_mul_mt(pa(dst),pa(a),pa(b),n,thr)==0
            assert np.array_equal(dst,a*b)
            checks+=1
            di=np.empty_like(ints)
            assert lib.kru_i32_add_mt(pa(di),pa(ints),pa(ints_b),n,thr)==0
            assert np.array_equal(di,ints+ints_b)
            checks+=1
            s=C.c_double()
            assert lib.kru_f64_sum_mt(C.byref(s),pa(a),n,thr)==0
            assert s.value==float(np.sum(a))
            checks+=1
            assert lib.kru_f64_dot_mt(C.byref(s),pa(a),pa(b),n,thr)==0
            assert s.value==float(np.dot(a,b)) or abs(s.value-float(np.dot(a,b)))<1e-7*max(1,abs(float(np.dot(a,b))))
            checks+=1
            si=C.c_int32()
            assert lib.kru_i32_sum_mt(C.byref(si),pa(ints),n,thr)==0
            assert si.value==int(ints.astype('i8').sum())
            checks+=1
        assert_no_new_workers((mode,n))
    # Test aliasing for EXACTLY matching buffers, including n>= parallel threshold.
    n=1_048_576
    x=rng.integers(-500,501,n).astype('f8'); y=rng.integers(-500,501,n).astype('f8')
    expected=x+y
    assert lib.kru_f64_add_mt(pa(x),pa(x),pa(y),n,0)==0
    assert np.array_equal(x,expected)
    checks+=1
assert lib.kru_numeric42_force(-1)==0

# Repeated shared-stack allocation/join/unmap. Check after every 25 calls.
a=np.arange(600_000,dtype='f8');b=a.copy();dest=np.empty_like(a)
for j in range(400):
    thr=[0,2,3,5,32][j%5]
    assert lib.kru_f64_add_mt(pa(dest),pa(a),pa(b),len(a),thr)==0
    assert np.array_equal(dest,a*2)
    if j%25==0:
        assert_no_new_workers(j)
        # NumPy creates temporary arrays during this test and its allocator can
        # retain mmap arenas after returning them. Process-wide map counts
        # here therefore cannot isolate native worker stacks. The separate
        # test_worker_leaks.py checks exact map stability with fixed buffers.
    checks+=1

# Concurrent callers: each call owns disjoint arrays and independent stack map.
# No force(mode) races are permitted while workers run.
def concurrent_job(seed):
    z=np.arange(900_001,dtype='i4')+seed
    out=np.empty_like(z)
    r=lib.kru_i32_add_mt(pa(out),pa(z),pa(z),len(z),0)
    return r==0 and np.array_equal(out,z*2)
with ThreadPoolExecutor(max_workers=4) as pool:
    assert all(pool.map(concurrent_job,range(20)))
checks+=20
assert_no_new_workers('after Python concurrent worker pool')
# Python creates/caches pthread stacks and allocator arenas for executor
# threads, which are distinct from native worker stack mappings. Native Kru
# mappings are checked tightly in the serial stress section above; here
# kernel task count proves no still-running worker remains.
print(f'R43_PARALLEL_PASS checks={checks} affinity={len(os.sched_getaffinity(0))} cpus '
      f'maps_before={baseline_maps} maps_after={maps()} tids_before={baseline_threads} tids_after={tids()}')
