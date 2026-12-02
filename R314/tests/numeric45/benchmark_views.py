#!/usr/bin/env python3
"""Development-only paired benchmark; preallocated arrays and randomized order.
External NumPy used only for independent numerical verification and baseline.
"""
from pathlib import Path
import ctypes as C
import json, os, random, statistics, sys, time
import numpy as np
R=Path(__file__).resolve().parents[2]
class V(C.Structure):
    _fields_=[('ptr',C.c_void_p),('capacity',C.c_size_t),('rows',C.c_size_t),('cols',C.c_size_t),('rs',C.c_size_t),('cs',C.c_size_t)]
old=C.CDLL(str(R/'build/libkru_numeric44.so'));new=C.CDLL(str(R/'build/libkru_numeric45.so'))
for lib in (old,new):
    for n in ('kru_f64_add_broadcast2_mt','kru_f64_mul_broadcast2_mt'):
        f=getattr(lib,n); f.argtypes=[C.POINTER(V),C.POINTER(V),C.POINTER(V),C.c_uint];f.restype=C.c_int

def wrap(x):
    return V(x.ctypes.data,x.size,*x.shape,x.shape[1] if x.ndim==2 else 0,1)

def cases():
    rows,cols=2048,2048
    base=np.arange(rows*cols,dtype='f8').reshape(rows,cols)/700+1
    rhs=base*.007
    yield 'dense',base,rhs,wrap(base),wrap(rhs)
    y=np.arange(cols,dtype='f8').reshape(1,cols)*.003
    yield 'row_broadcast',base,y,wrap(base),wrap(y)
    y=np.arange(rows,dtype='f8').reshape(rows,1)*.003
    yield 'column_broadcast',base,y,wrap(base),wrap(y)
    x=np.arange(rows*cols*2,dtype='f8').reshape(rows,cols*2)
    va=V(x.ctypes.data,x.size,rows,cols,cols*2,2)
    yield 'strided_cols',x[:,::2],rhs,va,wrap(rhs)
    y=np.array([[7.25]])
    yield 'scalar_broadcast',base,y,wrap(base),wrap(y)

raw={}
for casename,x,y,va,vb in cases():
    out=np.empty((2048,2048),dtype='f8');vo=wrap(out)
    results={}
    for op,ufunc in [('add',np.add),('mul',np.multiply)]:
        fname='kru_f64_'+op+'_broadcast2_mt'
        modes={'numpy':lambda:ufunc(x,y,out=out),
               'r44':lambda:getattr(old,fname)(C.byref(vo),C.byref(va),C.byref(vb),1),
               'r45':lambda:getattr(new,fname)(C.byref(vo),C.byref(va),C.byref(vb),1)}
        measures={name:[] for name in modes}
        for f in modes.values(): f()
        for ix in range(11):
            names=list(modes);random.Random(45000+ix).shuffle(names)
            for name in names:
                start=time.perf_counter_ns();result=modes[name]();elapsed=(time.perf_counter_ns()-start)/1e6
                assert name == "numpy" or result==0,(casename,op,name,result)
                measures[name].append(elapsed)
        modes['r45']()
        assert np.allclose(out,ufunc(x,y),rtol=0,atol=0),(casename,op)
        medians={k:round(statistics.median(v),4) for k,v in measures.items()}
        results[op]={'medians_ms':medians,'samples_ms':measures}
        print(casename,op,medians,flush=True)
    raw[casename]=results
output=R/'evidence/r45/benchmark_views.json'
output.parent.mkdir(parents=True,exist_ok=True)
output.write_text(json.dumps({'cases':raw,'cpu_quota':Path('/sys/fs/cgroup/cpu.max').read_text().strip(),'affinity':len(os.sched_getaffinity(0)), 'trials':11,'hardware':'shared container; serial R44/R45 comparison with NumPy preallocated out'},indent=2))
print('Saved',output)
