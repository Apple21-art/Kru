#!/usr/bin/env python3
"""Native candidate vs exact Python products, scratch and output canaries."""
from pathlib import Path
import ctypes as C,sys,random,json
ROOT=Path(__file__).resolve().parents[2];U=C.c_uint64;P=C.POINTER(U);Z=C.c_size_t;MASK=(1<<64)-1
lib=C.CDLL(str(Path(sys.argv[1]).resolve()));f=lib.kru_mp52_mul;f.argtypes=[P,P,P,Z,P,Z];f.restype=C.c_int;q=lib.kru_mp52_scratch_limbs;q.argtypes=[Z];q.restype=Z;rng=random.Random(144144);checks=0
for n in list(range(1,70))+[79,127,128,129,255,256,257,511,512,513,777,1023,1024,1025,2047,2048,2049,4095,4096,4097,8191,8192,8193,16384]:
 for mode in range(4 if n<600 else 1):
  mask=(1<<(64*n))-1;x=mask if mode==0 else 0 if mode==1 else 1<<(64*n-1) if mode==2 else rng.getrandbits(64*n);y=mask if mode==0 else rng.getrandbits(64*n)
  a=(U*n)(*[(x>>(64*i))&MASK for i in range(n)]);b=(U*n)(*[(y>>(64*i))&MASK for i in range(n)]);out=(U*(2*n+2))(*([0xdead1234beef5678]*(2*n+2)));p=C.cast(C.byref(out,8),P);need=q(n);s=(U*(need+1))();s[need]=0xcafedead
  assert f(a,b,p,n,s,need)==0
  want=x*y;assert all(p[i]==((want>>(64*i))&MASK) for i in range(2*n)),(n,mode);assert out[0]==out[-1]==0xdead1234beef5678 and s[need]==0xcafedead;checks+=1
print(json.dumps(dict(full_products=checks,seed=144144,failures=[])))
