#!/usr/bin/env python3
"""Independent NumPy oracle for checked positive-stride f64 2-D views.
Development tests only. R44 object is literal native machine code at runtime.
"""
import ctypes as C
import os
import random
from pathlib import Path
import numpy as np
ROOT=Path(__file__).resolve().parents[2]
L=C.CDLL(os.environ.get('KRU_NUMERIC44_SO',str(ROOT/'build/libkru_numeric44.so')))
class View(C.Structure):
    _fields_=[('data',C.c_void_p),('capacity',C.c_size_t),('rows',C.c_size_t),('cols',C.c_size_t),('row_stride',C.c_size_t),('col_stride',C.c_size_t)]
add=L.kru_f64_add_broadcast2_mt
mul=L.kru_f64_mul_broadcast2_mt
for fn in (add,mul):fn.argtypes=[C.POINTER(View),C.POINTER(View),C.POINTER(View),C.c_uint];fn.restype=C.c_int
rng=random.Random(44044)
checks=0

def v(arr,rows=None,cols=None,rstride=None,cstride=None,capacity=None):
    assert arr.dtype==np.float64 and arr.flags.c_contiguous
    rows=arr.shape[0] if rows is None and arr.ndim>1 else (rows if rows is not None else 1)
    cols=arr.shape[-1] if cols is None else cols
    return View(arr.ctypes.data,arr.size if capacity is None else capacity,rows,cols,
                cols if rstride is None else rstride,1 if cstride is None else cstride)

for rows,cols in ((1,1),(1,5),(7,1),(3,8),(13,17),(64,33),(512,1024),(1024,2048)):
    out=np.full((rows,cols),-999.5,dtype='f8')
    for sha,shb in [((rows,cols),(rows,cols)),((rows,cols),(1,cols)),
                    ((1,cols),(rows,1)),((1,1),(rows,cols)),((rows,1),(1,cols))]:
        a=np.arange(np.prod(sha),dtype='f8').reshape(sha)/13+1
        b=np.arange(np.prod(shb),dtype='f8').reshape(shb)/7-2
        for threads in (0,1,2,5,32):
            for fn,expected in ((add,a+b),(mul,a*b)):
                out[:]=-999.5
                vd,va,vb=v(out),v(a),v(b)
                rc=fn(C.byref(vd),C.byref(va),C.byref(vb),threads)
                assert rc==0,(fn.__name__,sha,shb,threads,rc)
                assert np.array_equal(out,expected),(fn.__name__,sha,shb,threads,'incorrect')
                checks+=1
# Create positive-stride/transposed/singleton-broadcast 2D views with controlled
# capacities, so the API must traverse metadata rather than assuming contiguous.
for _ in range(120):
    rows=rng.randint(2,20);cols=rng.randint(2,22)
    ar=rows if rng.randrange(3) else 1
    ac=cols if rng.randrange(3) else 1
    br=rows if rng.randrange(3) else 1
    bc=cols if rng.randrange(3) else 1
    arst=rng.randint(1,4);acst=rng.randint(1,3)
    brst=rng.randint(1,4);bcst=rng.randint(1,3)
    a=np.arange((ar-1)*arst*cols+(ac-1)*acst+1,dtype='f8')/9+0.5
    b=np.arange((br-1)*brst*cols+(bc-1)*bcst+1,dtype='f8')/11-0.5
    # Valid, nonoverlapping storage; complex regular positive strides.
    va=v(a,ar,ac,arst*cols,acst)
    vb=v(b,br,bc,brst*cols,bcst)
    out=np.full((rows,cols),-2.,dtype='f8');vd=v(out)
    a2=np.array([[a[r*va.row_stride+c*va.col_stride] for c in range(ac)] for r in range(ar)])
    b2=np.array([[b[r*vb.row_stride+c*vb.col_stride] for c in range(bc)] for r in range(br)])
    for fn,expected in ((add,np.broadcast_to(a2+b2,(rows,cols))),(mul,np.broadcast_to(a2*b2,(rows,cols)))):
        rc=fn(C.byref(vd),C.byref(va),C.byref(vb),0)
        assert rc==0,rc
        assert np.array_equal(out,expected),(fn.__name__,rows,cols,ar,ac,br,bc,arst,acst,brst,bcst,out[:2,:2],expected[:2,:2])
        checks+=1
# Dense alias is permitted and exact; partial overlap rejected with no stores.
x=np.arange(1_100_000,dtype='f8').reshape(1100,1000)
y=np.full_like(x,3)
for fn,expected in ((add,x+y),(mul,x*y)):
    temp=x.copy();vd=v(temp);va=v(temp);vb=v(y)
    assert fn(C.byref(vd),C.byref(va),C.byref(vb),0)==0
    assert np.array_equal(temp,expected)
    checks+=1
    temp=x.copy();buf=np.empty(temp.size+1,dtype='f8');buf[:-1]=temp.ravel()
    vo=View(buf.ctypes.data+8,buf.size-1,1100,1000,1000,1)
    ia=View(buf.ctypes.data,buf.size,1100,1000,1000,1)
    before=buf.copy()
    assert fn(C.byref(vo),C.byref(ia),C.byref(vb),0)==-2
    assert np.array_equal(buf,before)
    checks+=1
# Singletons must not modify output through source alias.
for fn in (add,mul):
    raw=np.zeros(100,dtype='f8');rhs=np.arange(100,dtype='f8').reshape(10,10)
    vd=View(raw.ctypes.data,100,10,10,10,1)
    va=View(raw.ctypes.data,100,1,1,0,0)
    vb=v(rhs)
    before=raw.copy()
    assert fn(C.byref(vd),C.byref(va),C.byref(vb),5)==-2
    assert np.array_equal(raw,before)
    checks+=1
# Invalid pointer arithmetic must fail closed even if indexing metadata fits.
for fn in (add,mul):
    a=np.ones((3,4));b=a.copy();out=np.empty_like(a)
    vd=v(out);va=v(a);vb=v(b)
    va.data=2**64-8
    assert fn(C.byref(vd),C.byref(va),C.byref(vb),0)==-2
    checks+=1
print(f'R44_VIEW_PASS cases={checks} affinity={len(os.sched_getaffinity(0))}')
