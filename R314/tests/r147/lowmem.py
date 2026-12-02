#!/usr/bin/env python3
"""Exact independent integer oracle; failure means a product/guard contract changed."""
import ctypes as C, random, sys
from pathlib import Path
lib=C.CDLL(str(Path(sys.argv[1]).resolve()))
assert hasattr(lib,'kru_mp52_mul_lowmem'), 'missing checked transform multiplication API'
U=C.c_uint64; P=C.POINTER(U); Z=C.c_size_t
query=lib.kru_mp52_lowmem_scratch_limbs; query.argtypes=[Z,Z];query.restype=Z
mul=lib.kru_mp52_mul_lowmem;mul.argtypes=[P,Z,P,Z,P,Z,P,Z];mul.restype=C.c_int
r=random.Random(146)
assert mul(None,0,None,123,None,0,None,0)==0
cases=0
sizes=[(n,n) for n in list(range(1,35))+[63,64,65,127,128,129,255,256,257,511,512,513,1023,1024,1025,2047,2048,2049,4096,8192]]
sizes += [(a,b) for a,b in [(1,1024),(2,1025),(3,2048),(127,2048),(1023,2048),(1024,2049),(4095,4096),(8192,1025)]]
for an,bn in sizes:
 for mode in range(4):
  def number(n):
   return (1<<(64*n))-1 if mode==0 else 0 if mode==1 else (1<<(64*n-1)) if mode==2 else r.getrandbits(64*n)
  av,bv=number(an),number(bn)
  def limbs(v,n):return (U*n).from_buffer_copy(v.to_bytes(n*8,'little'))
  a,b=limbs(av,an),limbs(bv,bn);need=query(an,bn)
  out=(U*(an+bn+2))(*([0xCAFE]* (an+bn+2)))
  scratch=(U*(need+2))(*([0xBEEF]*(need+2)))
  op=C.cast(C.byref(out,8),P);sp=C.cast(C.byref(scratch,8),P)
  assert mul(a,an,b,bn,op,an+bn,sp,need)==0,(an,bn,mode,'status')
  got=int.from_bytes(C.string_at(op,(an+bn)*8),'little')
  assert got==av*bv,(an,bn,mode,'product')
  assert out[0]==out[-1]==0xCAFE and scratch[0]==scratch[-1]==0xBEEF,(an,bn,'canary')
  cases+=1
print('PASS',cases,'full products and output/workspace canaries')
