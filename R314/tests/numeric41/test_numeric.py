#!/usr/bin/env python3
"""R41 offline correctness oracle. Development tool only; not a Kru build dependency."""
import ctypes as C
import os
from pathlib import Path
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
lib = C.CDLL(str(ROOT/os.environ.get('KRU_NUMERIC_SO','build/libkru_numeric41.so')))
u64=C.c_size_t
vp=C.c_void_p
lib.kru_i32_add.argtypes=[vp,vp,vp,u64]
lib.kru_i32_sum_wrap.argtypes=[vp,u64];lib.kru_i32_sum_wrap.restype=C.c_int32
for name in ['kru_f64_add','kru_f64_mul']:
    getattr(lib,name).argtypes=[vp,vp,vp,u64]
lib.kru_f64_axpy.argtypes=[vp,vp,vp,u64,C.c_double]
lib.kru_f64_sum.argtypes=[vp,u64];lib.kru_f64_sum.restype=C.c_double
lib.kru_f64_dot.argtypes=[vp,vp,u64];lib.kru_f64_dot.restype=C.c_double
class View2(C.Structure):
    _fields_=[('data',vp),('capacity',u64),('rows',u64),('cols',u64),('row_stride',u64),('col_stride',u64)]
lib.kru_f64_add_broadcast2.argtypes=[C.POINTER(View2)]*3
lib.kru_f64_add_broadcast2.restype=C.c_int

def addr(a): return a.ctypes.data

def vi(a, shape=None):
    if shape is None: shape=a.shape
    return View2(addr(a),a.nbytes//8,*shape,a.strides[0]//8,a.strides[1]//8)

rng=np.random.default_rng(41025)
count=0
for n in [0,1,2,3,4,5,7,8,9,31,32,33,256,257,1025,65539]:
    a=rng.integers(-(1<<31),1<<31,size=n,dtype=np.int32)
    b=rng.integers(-(1<<31),1<<31,size=n,dtype=np.int32)
    out=np.zeros(n,np.int32)
    lib.kru_i32_add(addr(out),addr(a),addr(b),n)
    assert np.array_equal(out,np.add(a,b,dtype=np.int32)),n
    expected=int(np.sum(a.astype(np.int64))%(1<<32))
    if expected>=1<<31: expected-=1<<32
    assert lib.kru_i32_sum_wrap(addr(a),n)==expected,n
    x=rng.uniform(-100,100,n).astype(np.float64)
    y=rng.uniform(-100,100,n).astype(np.float64)
    dst=np.zeros(n,np.float64)
    for name,op in [('kru_f64_add',np.add),('kru_f64_mul',np.multiply)]:
        getattr(lib,name)(addr(dst),addr(x),addr(y),n)
        assert np.array_equal(dst,op(x,y)),(name,n)
    lib.kru_f64_axpy(addr(dst),addr(x),addr(y),n,3.125)
    assert np.array_equal(dst,3.125*x+y),n
    # In-place aliases exact buffers, not shifted partial overlaps.
    copy=x.copy();lib.kru_f64_add(addr(copy),addr(copy),addr(y),n)
    assert np.array_equal(copy,x+y)
    assert np.isclose(lib.kru_f64_sum(addr(x),n),x.sum(),rtol=1e-12,atol=1e-9)
    assert np.isclose(lib.kru_f64_dot(addr(x),addr(y),n),np.dot(x,y),rtol=1e-12,atol=1e-9)
    count+=7

# Shapes and strides: no NumPy required at runtime, but use as oracle.
for rows,cols in [(1,1),(1,7),(5,1),(5,7),(23,31),(256,128)]:
    out=np.full((rows,cols),np.nan,dtype=np.float64)
    cases=[
        (rng.random((rows,cols)),rng.random((rows,cols))),
        (rng.random((1,cols)),rng.random((rows,1))),
        (rng.random((rows,1)),rng.random((1,cols))),
        (rng.random((1,1)),rng.random((rows,cols))),
    ]
    for a,b in cases:
        dest=vi(out); av=vi(a);bv=vi(b)
        assert lib.kru_f64_add_broadcast2(C.byref(dest),C.byref(av),C.byref(bv))==0
        assert np.array_equal(out,a+b),((rows,cols),a.shape,b.shape)
        count+=1
    # A matrix view whose row stride includes padding; do not write padding.
    padded=rng.random((rows,cols*2))
    a=padded[:,::2]
    b=rng.random((rows,cols))
    dest=vi(out)
    av=View2(addr(padded),padded.nbytes//8,rows,cols,cols*2,2)
    bv=vi(b)
    assert lib.kru_f64_add_broadcast2(C.byref(dest),C.byref(av),C.byref(bv))==0
    assert np.array_equal(out,a+b)
    count+=1

# Fail closed: invalid shape/stride/capacity/null never mutates output.
out=np.full((3,4),42.0)
a=np.ones((3,4)); b=np.ones((3,4))
def rejected(bad,code):
    d=vi(out); av=vi(a); bv=vi(b)
    before=out.copy()
    if bad=='shape': av.cols=2
    if bad=='capacity': av.capacity=11
    if bad=='bad_stride': av.row_stride=(1<<64)-1
    if bad=='null': av.data=0
    if bad=='output_too_small': d.capacity=11
    if bad=='output_stride':d.col_stride=2
    if bad=='overflow': av.row_stride=(1<<62)
    got=lib.kru_f64_add_broadcast2(C.byref(d),C.byref(av),C.byref(bv))
    assert got==code,(bad,got,code)
    assert np.array_equal(out,before),bad
for bad,code in [('shape',-1),('capacity',-2),('bad_stride',-2),('null',-3),('output_too_small',-2),('output_stride',-1),('overflow',-2)]:
    rejected(bad,code);count+=1

# Direct mmap/munmap API; clean error contracts and usable writable pages.
lib.kru_buffer_alloc.argtypes=[u64];lib.kru_buffer_alloc.restype=vp
lib.kru_buffer_release.argtypes=[vp,u64];lib.kru_buffer_release.restype=C.c_int
assert not lib.kru_buffer_alloc(0)
assert lib.kru_buffer_release(None,4096)==-1
for pages in (1,2,4096):
    nbytes=pages*4096
    ptr=lib.kru_buffer_alloc(nbytes)
    assert ptr,('mmap',pages)
    C.memset(ptr,0xA5,nbytes)
    assert C.string_at(ptr,1)==b'\xA5'
    assert lib.kru_buffer_release(ptr,nbytes)==0
    count+=1

# Randomized strided views and singleton-axis broadcasting oracle.
for _ in range(300):
    rows=int(rng.integers(1,18));cols=int(rng.integers(1,22))
    ar=rows if rng.integers(2) else 1
    ac=cols if rng.integers(2) else 1
    br=rows if rng.integers(2) else 1
    bc=cols if rng.integers(2) else 1
    sa=int(rng.integers(1,5)); sb=int(rng.integers(1,5))
    a_base=rng.uniform(-1,1,(ar,ac*sa))
    b_base=rng.uniform(-1,1,(br,bc*sb))
    a=a_base[:,::sa];b=b_base[:,::sb]
    out=np.zeros((rows,cols),dtype=np.float64)
    dest=vi(out)
    av=View2(addr(a_base),a_base.size,ar,ac,ac*sa,sa)
    bv=View2(addr(b_base),b_base.size,br,bc,bc*sb,sb)
    got=lib.kru_f64_add_broadcast2(C.byref(dest),C.byref(av),C.byref(bv))
    assert got==0,(got,rows,cols,ar,ac,br,bc,sa,sb)
    assert np.array_equal(out,np.broadcast_to(a+b,(rows,cols))),(rows,cols,ar,ac,br,bc,sa,sb)
    count+=1

# Big-data runtime: four 64 MiB vectors, observable checksums and sample data.
n=8_388_608
a=rng.uniform(-50,50,n).astype(np.float64)
b=rng.uniform(-50,50,n).astype(np.float64)
out=np.empty(n,np.float64)
lib.kru_f64_axpy(addr(out),addr(a),addr(b),n,1.125)
assert np.allclose(out,1.125*a+b,rtol=0,atol=0)
assert np.isclose(lib.kru_f64_dot(addr(a),addr(b),n),float(np.dot(a,b)),rtol=1e-10,atol=1e-6)
count+=2
print(f'R41_NUMERIC_ORACLE_PASS cases={count} large_f64_elements={n} large_data_bytes={3*n*8}')
