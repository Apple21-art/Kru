#!/usr/bin/env python3
"""Exact signed full-width stress test; one million-bit dividend with half-width divisor."""
import ctypes as C
import random,sys,time
rng=random.Random(531005)
lib=C.CDLL(sys.argv[1]);U=C.c_uint64;Z=C.c_size_t;P=C.POINTER(U);I=C.c_int
lib.kru_big53_sdivrem.argtypes=[P,Z,I,P,Z,I,P,Z,C.POINTER(I),P,Z,C.POINTER(I),P,Z]
lib.kru_big53_sdivrem.restype=I
n=16384;m=8192
am=rng.getrandbits(n*64)|(1<<(n*64-1))
bm=rng.getrandbits(m*64)|(1<<(m*64-1))
def limbs(v,k):return (U*k)(*(v>>(64*i)&((1<<64)-1) for i in range(k)))
a,b=limbs(am,n),limbs(bm,m)
q,r=limbs(0,n),limbs(0,m);temp=limbs(0,n+m+1);qs=I(9);rs=I(9)
t=time.monotonic()
assert lib.kru_big53_sdivrem(a,n,-1,b,m,1,q,n,C.byref(qs),r,m,C.byref(rs),temp,n+m+1)==0
elapsed=time.monotonic()-t
qn=sum(int(q[i])<<(64*i) for i in range(n));rn=sum(int(r[i])<<(64*i) for i in range(m))
wanted=divmod(am,bm)
assert (qn,rn)==wanted
assert (qs.value,rs.value)==(-1,-1)
assert (-am)==(-qn)*bm-rn
print(f'PASS: exact 1,048,576 / 524,288 bit signed quotient and remainder, {elapsed:.3f}s native division')
