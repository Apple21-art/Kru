#!/usr/bin/env python3
"""R48 independent broadcast/alias/lifetime tests, separate from timed code.
Development-only test; numpy is an oracle, never part of a Kru native build.
"""
import ctypes as ct
import os
import random
import gc
from pathlib import Path
import numpy as np
root=Path(__file__).resolve().parents[2]
lib=ct.CDLL(str(root/'build/libkru_numeric48.so'))
class View(ct.Structure):
    _fields_=[('ptr',ct.c_void_p),('cap',ct.c_size_t),('rows',ct.c_size_t),('cols',ct.c_size_t),('rs',ct.c_size_t),('cs',ct.c_size_t)]
def view(x, *, rows=None, cols=None, rs=None, cs=1, cap=None):
    if rows is None:rows=x.shape[0]
    if cols is None:cols=x.shape[1]
    if rs is None:rs=x.shape[-1]
    return View(x.ctypes.data, x.size if cap is None else cap,rows,cols,rs,cs)
fs=[]
for op in ('add','mul'):
    f=getattr(lib,'kru_f64_'+op+'_broadcast2_mt')
    f.argtypes=[ct.POINTER(View)]*3+[ct.c_uint]
    f.restype=ct.c_int
    fs.append((op,f))
force=lib.kru_numeric42_force
force.argtypes=[ct.c_int];force.restype=ct.c_int
rng=random.Random(480048)
checks=0
# Activation threshold: use >1 MiB of output for explicit worker tests, and
# >32 MiB for auto. Verify full arrays, not just the low eight exit bits.
for rows,cols in ((256,1024),(384,512),(1024,1024),(2048,2048),(4096,1024)):
    a=(np.arange(rows*cols,dtype=np.float64).reshape(rows,cols)%97)/4
    o=np.empty_like(a)
    cases={
        'row':np.arange(cols,dtype=np.float64).reshape(1,cols)/8,
        'column':np.arange(rows,dtype=np.float64).reshape(rows,1)/16,
        'scalar':np.array([[1.25]]),
        'dense':np.full_like(a,2.5),
        'both_scalar':np.array([[2.25]])}
    for mode in (0,1,2):
        if force(mode)!=0:
            print('R48 skip unsupported ISA',mode)
            continue
        for shape in ('row','column','scalar','dense'):
            b=cases[shape]
            for op,f in fs:
                for threads in (0,1,2,3,5,32):
                    o.fill(-100)
                    vd,va,vb=view(o),view(a),view(b)
                    status=f(ct.byref(vd),ct.byref(va),ct.byref(vb),threads)
                    assert status==0,(rows,cols,shape,op,mode,threads,status)
                    reference=(a+b) if op=='add' else (a*b)
                    assert np.array_equal(o,reference),(rows,cols,shape,op,mode,threads)
                    checks+=1
assert force(-1)==0
# Both-side broadcasting into dense output is a separate general-stride case.
for rows,cols in ((100,1000),(1024,512),(4096,1024)):
    a=np.linspace(0,1,rows,dtype=np.float64).reshape(rows,1)
    b=np.linspace(0,2,cols,dtype=np.float64).reshape(1,cols)
    out=np.full((rows,cols),-111,dtype=np.float64)
    for op,f in fs:
        for threads in (0,1,2,4):
            vd,va,vb=view(out),view(a),view(b)
            assert f(ct.byref(vd),ct.byref(va),ct.byref(vb),threads)==0
            assert np.array_equal(out,a+b if op=='add' else a*b)
            checks+=1
# Large irregular views exercise the cloned chunk-descriptor pointer arithmetic.
# These have non-unit column strides and non-trivial, odd-sized row chunks.
for rows,cols in ((257,512),(513,1024),(1027,512)):
    raw=np.arange(rows*cols*3,dtype='f8').reshape(rows,cols*3)/37
    rhs_raw=np.arange(cols*2,dtype='f8')/7
    a_view=View(raw.ctypes.data,raw.size,rows,cols,3*cols,3)
    b_view=View(rhs_raw.ctypes.data,rhs_raw.size,1,cols,2*cols,2)
    out=np.empty((rows,cols),dtype='f8');vd=view(out)
    a_reference=raw[:,::3]
    b_reference=rhs_raw[::2].reshape(1,cols)
    for op,f in fs:
        expected=(a_reference+b_reference) if op=='add' else (a_reference*b_reference)
        for workers in (0,1,2,3,5):
            out.fill(-10)
            assert f(ct.byref(vd),ct.byref(a_view),ct.byref(b_view),workers)==0
            assert np.array_equal(out,expected),('irregular chunk',rows,cols,op,workers)
            checks+=1
# Exact contiguous in-place is allowed; shifted alias must fail without stores.
for op,f in fs:
    a=np.arange(2048*2048,dtype=np.float64).reshape(2048,2048)
    b=np.full_like(a,2.25)
    va,vb=view(a),view(b)
    before=a.copy()
    assert f(ct.byref(va),ct.byref(va),ct.byref(vb),4)==0
    assert np.array_equal(a,before+b if op=='add' else before*b)
    checks+=1
    raw=np.arange(2048*2048+1,dtype=np.float64)
    output_view=View(raw.ctypes.data+8,raw.size-1,2048,2048,2048,1)
    input_view=View(raw.ctypes.data,raw.size,2048,2048,2048,1)
    old=raw.copy()
    assert f(ct.byref(output_view),ct.byref(input_view),ct.byref(vb),32)==-2
    assert np.array_equal(raw,old)
    checks+=1
# Fix buffers before measuring maps, so NumPy-created mappings do not count.
a=np.linspace(0,100,512*1024,dtype='f8').reshape(512,1024)
b=np.arange(1024,dtype='f8').reshape(1,1024)
o=np.empty_like(a)
va,vb,vo=view(a),view(b),view(o)
add=fs[0][1]
for _ in range(10): assert add(ct.byref(vo),ct.byref(va),ct.byref(vb),4)==0
gc.collect()
mb=lambda: len(Path('/proc/self/maps').read_text().splitlines())
threads=lambda:len(list(Path('/proc/self/task').iterdir()))
before=(mb(),threads())
for i in range(2000):
    limit=(0,2,3,5,32)[i%5]
    assert add(ct.byref(vo),ct.byref(va),ct.byref(vb),limit)==0
assert np.array_equal(o,a+b)
after=(mb(),threads())
assert after[0] <= before[0] and after[1] == before[1],('worker mapping or thread growth',before,after)
print('R48_VIEW_ORACLE_PASS',checks,'lifetime_calls=2000','maps_tasks',before,after,flush=True)
