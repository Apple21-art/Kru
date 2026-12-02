#!/usr/bin/env python3
"""Offline, independent differential oracle for runtime CPU dispatch and owned mappings."""
import ctypes as C
import math
import os
import random
import struct
from pathlib import Path
import numpy as np

root = Path(__file__).resolve().parents[2]
lib = C.CDLL(str(root/'build/libkru_numeric42.so'))
vp=C.c_void_p; N=C.c_size_t
lib.kru_numeric42_isa.restype=C.c_int
lib.kru_numeric42_detect.restype=C.c_int
lib.kru_numeric42_force.argtypes=[C.c_int];lib.kru_numeric42_force.restype=C.c_int
for name in ['kru_f64_add','kru_f64_mul','kru_i32_add']:
    getattr(lib,name).argtypes=[vp,vp,vp,N]
lib.kru_f64_axpy.argtypes=[vp,vp,vp,N,C.c_double]
lib.kru_i32_sum_wrap.argtypes=[vp,N];lib.kru_i32_sum_wrap.restype=C.c_int32
lib.kru_f64_sum.argtypes=[vp,N];lib.kru_f64_sum.restype=C.c_double
lib.kru_f64_dot.argtypes=[vp,vp,N];lib.kru_f64_dot.restype=C.c_double

class Buffer(C.Structure):
    _fields_=[('ptr',vp),('bytes',N)]
lib.kru_owned_buffer_open.argtypes=[C.POINTER(Buffer),N]
lib.kru_owned_buffer_open.restype=C.c_int
lib.kru_owned_buffer_close.argtypes=[C.POINTER(Buffer)]
lib.kru_owned_buffer_close.restype=C.c_int
lib.kru_owned_live_allocations.restype=N
lib.kru_owned_live_bytes.restype=N

def addr(a):return a.ctypes.data

# A test forcing unsupported AVX2 is allowed to fail, but may NEVER crash a CPU
# without AVX2. Numeric 0 denotes mandatory baseline SSE2.
supported_level=lib.kru_numeric42_detect()
assert supported_level in (0,1,2)
assert lib.kru_numeric42_force(17)==-1
assert lib.kru_numeric42_force(-2)==-1
if supported_level==0:
    assert lib.kru_numeric42_force(1)==-1
assert lib.kru_numeric42_force(-1)==0
assert lib.kru_numeric42_isa()==supported_level
count=0
rng=np.random.default_rng(42)
for mode in range(supported_level+1):
    assert lib.kru_numeric42_force(mode)==0
    assert lib.kru_numeric42_isa()==mode
    for n in [0,1,2,3,4,5,7,8,9,15,16,17,31,32,33,63,64,65,127,128,129,257,1023,1025,65539]:
        x=rng.uniform(-100,100,n).astype('f8');y=rng.uniform(-100,100,n).astype('f8')
        out=np.empty(n,dtype='f8')
        for name,op in [('kru_f64_add',np.add),('kru_f64_mul',np.multiply)]:
            getattr(lib,name)(addr(out),addr(x),addr(y),n)
            assert np.array_equal(out,op(x,y)),(mode,name,n)
            count+=1
        lib.kru_f64_axpy(addr(out),addr(x),addr(y),n,1.125)
        assert np.array_equal(out,1.125*x+y),(mode,'axpy',n)
        count+=1
        # Alias is supported for exact buffer equality, not partial overlap.
        xx=x.copy();lib.kru_f64_add(addr(xx),addr(xx),addr(y),n)
        assert np.array_equal(xx,x+y)
        count+=1
        assert np.isclose(lib.kru_f64_sum(addr(x),n),x.sum(),rtol=2e-12,atol=1e-9)
        assert np.isclose(lib.kru_f64_dot(addr(x),addr(y),n),np.dot(x,y),rtol=2e-12,atol=1e-9)
        count+=2
        ai=rng.integers(-(1<<31),(1<<31),size=n,dtype=np.int32)
        bi=rng.integers(-(1<<31),(1<<31),size=n,dtype=np.int32)
        di=np.empty(n,np.int32)
        lib.kru_i32_add(addr(di),addr(ai),addr(bi),n)
        assert np.array_equal(di,ai+bi)
        expect=int(ai.astype('i8').sum()&0xffffffff)
        if expect>=1<<31: expect-=1<<32
        assert lib.kru_i32_sum_wrap(addr(ai),n)==expect
        count+=2

# Detect regressions in cold first-call dispatch as well.
assert lib.kru_numeric42_force(-1)==0
x=np.arange(32,dtype='f8');out=np.zeros_like(x)
lib.kru_f64_add(addr(out),addr(x),addr(x),32)
assert np.array_equal(out,x*2)
count+=1

# Owned mappings are self-describing; reject invalid and double releases.
assert lib.kru_owned_buffer_open(None,100)==-1
assert lib.kru_owned_buffer_close(None)==-1
assert lib.kru_owned_live_allocations()==0
assert lib.kru_owned_live_bytes()==0
empty=Buffer()
assert lib.kru_owned_buffer_open(C.byref(empty),0)==-1
assert not empty.ptr and not empty.bytes
assert lib.kru_owned_buffer_close(C.byref(empty))==-1
assert lib.kru_owned_buffer_open(C.byref(empty),4097)==0
assert empty.ptr and empty.bytes==4097
assert lib.kru_owned_live_allocations()==1
assert lib.kru_owned_live_bytes()==4097
assert lib.kru_owned_buffer_open(C.byref(empty),4096)==-1
C.memset(empty.ptr,0xAC,4097)
assert C.string_at(empty.ptr,1)==b'\xac'
assert lib.kru_owned_buffer_close(C.byref(empty))==0
assert not empty.ptr and empty.bytes==0
assert lib.kru_owned_live_allocations()==0
assert lib.kru_owned_live_bytes()==0
assert lib.kru_owned_buffer_close(C.byref(empty))==-1
count+=8

# Thousands of varied map/unmap lifetimes; an unreleased mapping leaves a
# readable, named /proc/self/maps entry and increases the count.
def mmap_count():
    return len(Path('/proc/self/maps').read_text().splitlines())
before=mmap_count()
for j in range(1600):
    b=Buffer()
    sz=1+(j*7919)%196609
    assert lib.kru_owned_buffer_open(C.byref(b),sz)==0
    C.memset(b.ptr,j%251,sz)
    assert lib.kru_owned_buffer_close(C.byref(b))==0
    count+=1
# Loader and numpy may add some permanent mappings while running, so allow 2.
after=mmap_count()
assert after<=before+2,(before,after)
assert lib.kru_owned_live_allocations()==0
assert lib.kru_owned_live_bytes()==0
print(f'R42_DISPATCH_AND_LEAK_PASS cases={count} max_isa={supported_level} maps_before={before} maps_after={after}')
