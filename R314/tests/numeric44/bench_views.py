#!/usr/bin/env python3
"""Optional paired in-memory 2D ufunc comparison, not an optimizer oracle.

NumPy uses out= to avoid allocating output in the timed region; the native
Kru view API also reuses all preallocated buffers. No file I/O is timed.
"""
import ctypes as C
import json,os,random,statistics,time
from pathlib import Path
import numpy as np
ROOT=Path(__file__).resolve().parents[2]
L=C.CDLL(str(ROOT/'build/libkru_numeric44.so'))
class V(C.Structure):
    _fields_=[('ptr',C.c_void_p),('capacity',C.c_size_t),('rows',C.c_size_t),('cols',C.c_size_t),('rs',C.c_size_t),('cs',C.c_size_t)]
for name in ('kru_f64_add_broadcast2_mt','kru_f64_mul_broadcast2_mt'):
    f=getattr(L,name);f.argtypes=[C.POINTER(V),C.POINTER(V),C.POINTER(V),C.c_uint];f.restype=C.c_int
rows,cols=2048,4096;n=rows*cols
x=(np.arange(n,dtype='f8')%1200).reshape(rows,cols)
y=(np.arange(n,dtype='f8')%37).reshape(rows,cols)
z=np.empty_like(x)
a=V(x.ctypes.data,n,rows,cols,cols,1)
b=V(y.ctypes.data,n,rows,cols,cols,1)
o=V(z.ctypes.data,n,rows,cols,cols,1)
results={}
for tag,kru,ufunc in [('add','kru_f64_add_broadcast2_mt',np.add),('mul','kru_f64_mul_broadcast2_mt',np.multiply)]:
    f=getattr(L,kru)
    calls={'numpy':lambda:ufunc(x,y,out=z),'kru1':lambda: f(C.byref(o),C.byref(a),C.byref(b),1),'kruauto':lambda:f(C.byref(o),C.byref(a),C.byref(b),0)}
    for tag2,fun in calls.items():
        assert fun()==0 if tag2!='numpy' else True
    measures={k:[] for k in calls}
    labels=list(calls)
    for trial in range(7):
        random.Random(44+trial).shuffle(labels)
        for mode in labels:
            t=time.perf_counter_ns();result=calls[mode]();duration=(time.perf_counter_ns()-t)/1e6
            if mode!='numpy':assert result==0
            measures[mode].append(duration)
    assert np.array_equal(z,ufunc(x,y)),tag
    med={k:round(statistics.median(measures[k]),3) for k in measures}
    results[tag]={'median_ms':med,'all_ms':measures}
    print(f'{tag}: numpy(out)= {med["numpy"]} ms, Kru 1T= {med["kru1"]} ms, Kru auto= {med["kruauto"]} ms',flush=True)
p=ROOT/'evidence/r44/view_benchmark.json';p.parent.mkdir(parents=True,exist_ok=True)
p.write_text(json.dumps({'rows':rows,'cols':cols,'trials':7,'available_cpus':len(os.sched_getaffinity(0)),
  'method':'preallocated arrays, output reused, shared VM 7 interleaved medians; numpy(out=) single-thread ufunc',
  'results':results},indent=2)+'\n')
