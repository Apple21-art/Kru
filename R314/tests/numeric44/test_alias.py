#!/usr/bin/env python3
"""R44 experimental kernel contract oracle: fail closed on unsafe spans.

Python only orchestrates native calls in optional verification. All checked
operations execute in the actual freestanding x86-64 numeric object.
"""
import ctypes as C
import os
import random
from pathlib import Path

ROOT=Path(__file__).resolve().parents[2]
L=C.CDLL(os.environ.get('KRU_NUMERIC44_SO',str(ROOT/'build/libkru_numeric44.so')))
P,N,U=C.c_void_p,C.c_size_t,C.c_uint
binary=(('kru_f64_add_mt',8),('kru_f64_mul_mt',8),('kru_i32_add_mt',4))
for name,_ in binary:
    f=getattr(L,name);f.argtypes=(P,P,P,N,U);f.restype=C.c_int
for name,arity in (('kru_f64_sum_mt',4),('kru_f64_dot_mt',5),('kru_i32_sum_mt',6)):
    f=getattr(L,name);f.restype=C.c_int
    f.argtypes=(P,P,P,N,U) if arity==5 else (P,P,N,U)

rng=random.Random(440)
checks=0
for name,width in binary:
    f=getattr(L,name)
    for n in [1,2,3,7,16,32,64,129,8192,262144,524289]:
        # Buffer allocated BEFORE all alias tests; sentinels detect writes.
        memory=(C.c_ubyte*(width*(n+8)*4))()
        start=C.addressof(memory)
        a=start+width*(n+8)
        b=start+width*2*(n+8)
        out=start+width*3*(n+8)
        assert f(out,a,b,n,0)==0
        checks+=1
        assert f(a,a,b,n,0)==0
        checks+=1
        assert f(b,a,b,n,0)==0
        checks+=1
        # Both input ranges can overlap freely because they are only read.
        assert f(out,a,a+width,n-1,2)==0
        checks+=1
        for dest,aa,bb in [
                (a+width,a,b),(a-width,a,b),(b+width,a,b),
                (b-width,a,b),(a,b,a+width), (b,a+width,b),
                (a,a,b+width)]:
            # A number of the cases above intentionally overlap out and at
            # least one input and must be rejected before output writes.
            if not any(dest!=inp and dest < inp+n*width and inp < dest+n*width for inp in (aa,bb)):
                continue
            begin=bytes(memory)
            got=f(dest,aa,bb,n,3)
            assert got==-1,(name,n,dest-aa,dest-bb,got)
            assert bytes(memory)==begin,(name,n,'partial overlap mutated bytes')
            checks+=1
        for bad in ((2**64-width, a, b),(out,2**64-width,b),(out,a,2**64-width)):
            before=bytes(memory)
            assert f(*bad,n,2)==-1,(name,n,bad)
            assert bytes(memory)==before
            checks+=1
        for bad in ((out,0,b),(out,a,0),(0,a,b)):
            assert f(*bad,n,2)==-1
            checks+=1
        assert f(out,a,b,2**64//width,2)==-1
        checks+=1
# Reductions intentionally permit output *within* inputs because the scalar
# store happens after all input loads, even for the parallel reduction path.
for name,width in [('kru_f64_sum_mt',8),('kru_i32_sum_mt',4)]:
    f=getattr(L,name)
    src=(C.c_ubyte*(width*1_048_580))()
    base=C.addressof(src)
    for threads in (0,1,2,5,32):
        assert f(base+width*15,base,1_048_576,threads)==0
        assert f(2**64-width,base,8,threads)==-1
        assert f(base,2**64-width,8,threads)==-1
        checks+=3
# Do not leak VMAs or child threads on repeated rejections.
def count(path):
    return sum(1 for _ in Path(path).iterdir()) if path.endswith('/task') else sum(1 for _ in open(path))
n=1_048_576; width=8
storage=(C.c_double*(n+8))()
p=C.addressof(storage)
f=L.kru_f64_add_mt
assert f(p+8,p,p,n,32)==-1
before=count('/proc/self/maps'),count('/proc/self/task')
for i in range(2000):
    assert f(p+8,p,p,n,32)==-1
    if i%100==0:
        assert (count('/proc/self/maps'),count('/proc/self/task'))==before
    checks+=1
print(f'R44_ALIAS_PASS checks={checks} maps_tasks={before} affinity={len(os.sched_getaffinity(0))}')
