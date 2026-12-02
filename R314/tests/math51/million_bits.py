#!/usr/bin/env python3
"""One-million-bit exact product and 2k repeat-lifetime checks."""
import ctypes as c,random,sys,os
L=c.c_uint64;P=c.POINTER(L);S=c.c_size_t
lib=c.CDLL(sys.argv[1]);m=lib.kru_mp51_mul;m.argtypes=[P,P,P,S,P,S];m.restype=c.c_int
lib.kru_mp51_scratch_limbs.argtypes=[S];lib.kru_mp51_scratch_limbs.restype=S
r=random.Random(0x51451)
for n in (4096,8192,16384):
 a=(L*n)(*(r.getrandbits(64) for _ in range(n)))
 b=(L*n)(*(r.getrandbits(64) for _ in range(n)))
 dest=(L*(2*n))();req=lib.kru_mp51_scratch_limbs(n);scratch=(L*req)()
 assert m(a,b,dest,n,scratch,req)==0
 x=sum(int(v)<<(64*i) for i,v in enumerate(a))
 y=sum(int(v)<<(64*i) for i,v in enumerate(b))
 actual=sum(int(v)<<(64*i) for i,v in enumerate(dest))
 assert actual==x*y
 print('PASS full exact product',64*n,'bits, scratch KiB',req*8//1024,flush=True)
# Tests native resource lifetime only: repeated calls to library that allocates nothing.
n=65;a=(L*n)(*range(n));b=(L*n)(*(n-i for i in range(n)));out=(L*(2*n))();sn=lib.kru_mp51_scratch_limbs(n);scratch=(L*sn)()
def mappings():return len(open('/proc/self/maps').read().splitlines())
for _ in range(32):m(a,b,out,n,scratch,sn)
pre=mappings()
for i in range(2000):
 assert m(a,b,out,n,scratch,sn)==0
post=mappings()
assert pre==post,(pre,post)
print('PASS 2,000 native lifetimes; maps',pre,'->',post)
