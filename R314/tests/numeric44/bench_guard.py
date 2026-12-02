#!/usr/bin/env python3
"""Paired same-process R43 vs R44 native-array timing, optional development only.
Preallocated data; nine randomized interleaved rounds per operation/mode.
Includes Python ctypes call overhead but not numpy allocation or disk I/O.
"""
import ctypes as C
import json
import os
import random
import statistics
import time
from pathlib import Path
import numpy as np
ROOT=Path(__file__).resolve().parents[2]
P,N,U=C.c_void_p,C.c_size_t,C.c_uint
versions={tag:C.CDLL(str(ROOT/f'build/libkru_numeric{tag}.so')) for tag in (43,44)}
for lib in versions.values():
    for name in ('kru_f64_add_mt','kru_f64_mul_mt','kru_i32_add_mt'):
        f=getattr(lib,name);f.argtypes=(P,P,P,N,U);f.restype=C.c_int
    lib.kru_f64_sum_mt.argtypes=(P,P,N,U);lib.kru_f64_sum_mt.restype=C.c_int
    lib.kru_f64_dot_mt.argtypes=(P,P,P,N,U);lib.kru_f64_dot_mt.restype=C.c_int
    lib.kru_i32_sum_mt.argtypes=(P,P,N,U);lib.kru_i32_sum_mt.restype=C.c_int
n=int(os.environ.get('KRU44_BENCH_N','8388608'))
assert 10000<=n<=100000000
x=np.arange(n,dtype=np.int32)%997;xi=x.copy(); yi=(x*3-4).copy(); d_i=np.empty_like(xi)
a=x.astype('f8');b=yi.astype('f8'); d=np.empty_like(a)
res=C.c_double();res_i=C.c_int32()
tests={
 'f64 add':('kru_f64_add_mt',(d.ctypes.data,a.ctypes.data,b.ctypes.data,n)),
 'f64 mul':('kru_f64_mul_mt',(d.ctypes.data,a.ctypes.data,b.ctypes.data,n)),
 'i32 add':('kru_i32_add_mt',(d_i.ctypes.data,xi.ctypes.data,yi.ctypes.data,n)),
 'f64 sum':('kru_f64_sum_mt',(C.byref(res),a.ctypes.data,n)),
 'f64 dot':('kru_f64_dot_mt',(C.byref(res),a.ctypes.data,b.ctypes.data,n)),
 'i32 sum':('kru_i32_sum_mt',(C.byref(res_i),xi.ctypes.data,n)),
}
trials=int(os.environ.get('KRU44_BENCH_TRIALS','9'))
out={}
for label,(symbol,args) in tests.items():
    out[label]={}
    for thr in (1,0):
        order=[43,44]*trials
        random.Random(44+thr).shuffle(order)
        durations={43:[],44:[]}
        for tag in (43,44):
            assert getattr(versions[tag],symbol)(*args,thr)==0
        for tag in order:
            fn=getattr(versions[tag],symbol)
            begin=time.perf_counter_ns()
            code=fn(*args,thr)
            elapsed=(time.perf_counter_ns()-begin)/1e6
            assert code==0
            durations[tag].append(elapsed)
        med={str(tag):round(statistics.median(durations[tag]),3) for tag in (43,44)}
        out[label][str(thr)]={'median_ms':med,'R44_over_R43':round(med['44']/med['43'],3)}
        print(f'{label:9} threads={thr} R43={med["43"]:8.3f}ms R44={med["44"]:8.3f}ms ratio={med["44"]/med["43"]:.3f}',flush=True)
res_path=ROOT/'evidence/r44/paired_performance.json'
res_path.parent.mkdir(parents=True,exist_ok=True)
res_path.write_text(json.dumps({'n':n,'trials':trials,'affinity':len(os.sched_getaffinity(0)),
  'method':'paired randomized same-process preallocated buffers, native kernels, shared VM; lower is faster',
  'results':out},indent=2)+'\n')
