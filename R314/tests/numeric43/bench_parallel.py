#!/usr/bin/env python3
"""Offline reproducible same-process interleaved multicore throughput benchmark.
This is a developer benchmark, never used by Kru's native build.
"""
import ctypes as C
import json,os,random,statistics,time
from pathlib import Path
import numpy as np
ROOT=Path(__file__).resolve().parents[2]
lib=C.CDLL(str(ROOT/'build/libkru_numeric43.so'))
P,N,U=C.c_void_p,C.c_size_t,C.c_uint
for name in ('kru_f64_add_mt','kru_f64_mul_mt','kru_i32_add_mt'):
    f=getattr(lib,name);f.argtypes=[P,P,P,N,U];f.restype=C.c_int
lib.kru_f64_dot_mt.argtypes=[P,P,P,N,U];lib.kru_f64_dot_mt.restype=C.c_int
lib.kru_f64_sum_mt.argtypes=[P,P,N,U];lib.kru_f64_sum_mt.restype=C.c_int
lib.kru_i32_sum_mt.argtypes=[P,P,N,U];lib.kru_i32_sum_mt.restype=C.c_int
size=int(os.environ.get('N','8388608'))
rng=np.random.default_rng(439)
a=rng.integers(-100,101,size,dtype=np.int32).astype('f8')
b=rng.integers(-100,101,size,dtype=np.int32).astype('f8')
d=np.empty_like(a)
ai=a.astype('i4');bi=b.astype('i4');di=np.empty_like(ai)
out=C.c_double();outi=C.c_int32()
args={
 'f64-add':('kru_f64_add_mt',(d.ctypes.data,a.ctypes.data,b.ctypes.data,size),lambda: np.array_equal(d,a+b)),
 'f64-mul':('kru_f64_mul_mt',(d.ctypes.data,a.ctypes.data,b.ctypes.data,size),lambda: np.array_equal(d,a*b)),
 'i32-add':('kru_i32_add_mt',(di.ctypes.data,ai.ctypes.data,bi.ctypes.data,size),lambda: np.array_equal(di,ai+bi)),
 'f64-sum':('kru_f64_sum_mt',(C.byref(out),a.ctypes.data,size),lambda: abs(out.value-float(a.sum()))<1e-7),
 'f64-dot':('kru_f64_dot_mt',(C.byref(out),a.ctypes.data,b.ctypes.data,size),lambda: abs(out.value-float(np.dot(a,b)))<1e-6*max(1,abs(float(np.dot(a,b))))),
 'i32-sum':('kru_i32_sum_mt',(C.byref(outi),ai.ctypes.data,size),lambda: outi.value==int(ai.astype('i8').sum())),
}
trials=int(os.environ.get('TRIALS','9'))
results={}
for name,(fun,p,check) in args.items():
    f=getattr(lib,fun)
    modes=[1,2,3,5,0] if len(os.sched_getaffinity(0))>=5 else [1,2,0]
    # run all variants first to warm up dispatcher, CPU and memory mappings
    for t in modes:
        assert f(*p,t)==0
        assert check(),name
    measures={str(t):[] for t in modes}
    order=list(modes)
    rand=random.Random(43)
    for k in range(trials):
        rand.shuffle(order)
        for t in order:
            start=time.perf_counter_ns();rc=f(*p,t); elapsed=(time.perf_counter_ns()-start)/1e6
            assert rc==0
            measures[str(t)].append(elapsed)
    assert check(),name
    meds={t:round(statistics.median(values),3) for t,values in measures.items()}
    results[name]={'median_ms':meds,'speedup_auto_vs_1':round(meds['1']/meds['0'],3),'all_ms':measures}
    print(name,meds,'auto_speedup',results[name]['speedup_auto_vs_1'],flush=True)
output=Path(os.environ.get('REPORT_JSON',str(ROOT/'evidence/r43/parallel_benchmark.json')))
output.parent.mkdir(parents=True,exist_ok=True)
output.write_text(json.dumps({'n':size,'trials':trials,'affinity_cpus':len(os.sched_getaffinity(0)),
    'benchmark':'same-process, preallocated arrays, randomized interleaved order, same semantics, warmup',
    'results':results},indent=2)+'\n')
