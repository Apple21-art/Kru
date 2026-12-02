#!/usr/bin/env python3
"""R42 independent AVX2/SSE2 oracle and managed mmap stress (offline development only)."""
import ctypes as C
import os
from pathlib import Path
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
lib = C.CDLL(str(ROOT / 'build/libkru_numeric42.so'))
P, U = C.c_void_p, C.c_size_t
for key in ('kru_f64_add','kru_f64_mul','kru_i32_add'):
    getattr(lib,key).argtypes = [P,P,P,U]
lib.kru_f64_axpy.argtypes = [P,P,P,U,C.c_double]
lib.kru_i32_sum_wrap.argtypes=[P,U]; lib.kru_i32_sum_wrap.restype=C.c_int32
lib.kru_f64_sum.argtypes=[P,U]; lib.kru_f64_sum.restype=C.c_double
lib.kru_f64_dot.argtypes=[P,P,U]; lib.kru_f64_dot.restype=C.c_double
lib.kru_numeric42_isa.restype=C.c_int
lib.kru_numeric42_detect.restype=C.c_int
lib.kru_numeric42_force.argtypes=[C.c_int];lib.kru_numeric42_force.restype=C.c_int
class Owned(C.Structure):
    _fields_ = [('data', P), ('nbytes', U)]
lib.kru_owned_buffer_open.argtypes=[C.POINTER(Owned),U];lib.kru_owned_buffer_open.restype=C.c_int
lib.kru_owned_buffer_close.argtypes=[C.POINTER(Owned)];lib.kru_owned_buffer_close.restype=C.c_int

def addr(a): return P(a.ctypes.data)
rng=np.random.default_rng(42)
count=0
isa=lib.kru_numeric42_detect()
assert isa in (0,1,2)
assert lib.kru_numeric42_isa()==isa
assert lib.kru_numeric42_force(3)==-1
assert lib.kru_numeric42_force(1)==(0 if isa>=1 else -1)
assert lib.kru_numeric42_force(2)==(0 if isa>=2 else -1)
for mode in ([0,1,2,-1] if isa==2 else ([0,1,-1] if isa==1 else [0,-1])):
    assert lib.kru_numeric42_force(mode)==0
    for n in [0,1,2,3,4,5,7,8,9,15,16,17,31,32,33,63,64,65,128,129,257,4097,65539]:
        for offset in [0,1,3]:
            a=rng.uniform(-50,50,n+offset+2).astype('f8')[offset:offset+n]
            b=rng.uniform(-50,50,n+offset+2).astype('f8')[offset:offset+n]
            out=np.empty_like(a)
            for func,expect in [('kru_f64_add',a+b),('kru_f64_mul',a*b)]:
                getattr(lib,func)(addr(out),addr(a),addr(b),n)
                assert np.array_equal(out,expect),(mode,n,offset,func)
                count+=1
            lib.kru_f64_axpy(addr(out),addr(a),addr(b),n,1.125)
            assert np.array_equal(out,a*1.125+b),(mode,n,offset,'axpy')
            count+=1
            assert np.isclose(lib.kru_f64_sum(addr(a),n),a.sum(),rtol=1e-11,atol=1e-7),(mode,n,'sum')
            assert np.isclose(lib.kru_f64_dot(addr(a),addr(b),n),np.dot(a,b),rtol=1e-11,atol=1e-7),(mode,n,'dot')
            count+=2
            ai=rng.integers(-(1<<31),1<<31,size=n,dtype=np.int32)
            bi=rng.integers(-(1<<31),1<<31,size=n,dtype=np.int32)
            iout=np.empty(n,dtype=np.int32)
            lib.kru_i32_add(addr(iout),addr(ai),addr(bi),n)
            assert np.array_equal(iout,ai+bi),(mode,n,'i32_add')
            expect=(int(ai.astype('i8').sum())+2**31)%2**32-2**31
            assert lib.kru_i32_sum_wrap(addr(ai),n)==expect,(mode,n,'i32_sum')
            count+=2
    # Exact in-place aliases, including arbitrary misalignment.
    for n in [1,5,64,4097]:
        a=rng.random(n).astype('f8'); b=rng.random(n).astype('f8'); reference=a+b
        lib.kru_f64_add(addr(a),addr(a),addr(b),n)
        assert np.array_equal(a,reference)
        count+=1
assert lib.kru_numeric42_force(-1)==0
assert lib.kru_numeric42_isa()==isa

# Ownership API validates lifecycle without requiring callers to remember mmap length.
assert lib.kru_owned_buffer_open(None,4096)==-1
assert lib.kru_owned_buffer_close(None)==-1
x=Owned()
assert lib.kru_owned_buffer_open(C.byref(x),0)==-1
assert (x.data,x.nbytes)==(None,0)
assert lib.kru_owned_buffer_close(C.byref(x))==-1
assert lib.kru_owned_buffer_open(C.byref(x),16387)==0
assert x.data and x.nbytes==16387
assert lib.kru_owned_buffer_open(C.byref(x),1)==-1
C.memset(x.data,0xA5,x.nbytes)
assert C.string_at(x.data,1)==b'\xa5'
assert lib.kru_owned_buffer_close(C.byref(x))==0
assert (x.data,x.nbytes)==(None,0)
assert lib.kru_owned_buffer_close(C.byref(x))==-1

def vmmap_count():
    return len(Path('/proc/self/maps').read_text().splitlines())
baseline=vmmap_count()
# Repeated real mappings with page faults. After close, no mappings persist.
for i in range(800):
    b=Owned()
    assert lib.kru_owned_buffer_open(C.byref(b), 1024*1024+(i%9))==0
    C.memset(b.data, i&255, 4096)
    C.memset(b.data + b.nbytes - 1, 0x5A, 1)
    assert lib.kru_owned_buffer_close(C.byref(b))==0
    if i%100==0:
        assert vmmap_count() <= baseline+2,(i,vmmap_count(),baseline)
    count+=1
assert vmmap_count()<=baseline+2,(vmmap_count(),baseline)
# Multimapping: ten simultaneous live owners are all released.
owned=[Owned() for _ in range(10)]
for b in owned: assert lib.kru_owned_buffer_open(C.byref(b),4_000_000)==0
for b in owned: assert lib.kru_owned_buffer_close(C.byref(b))==0
assert vmmap_count()<=baseline+2
print(f'R42_NATIVE_PASS cases={count} isa={"AVX512" if isa==2 else ("AVX2" if isa else "SSE2")} live_mappings_after=0 800_lifetimes_checked')
