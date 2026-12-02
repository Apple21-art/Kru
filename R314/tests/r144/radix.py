#!/usr/bin/env python3
"""Exact R-c product, swapped input, near-miss no-write and limb-boundary checks."""
from pathlib import Path
import ctypes as C,json,random,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[2];U=C.c_uint64;P=C.POINTER(U);MASK=(1<<64)-1
src=ROOT/'runtime/math52/radix144.S';assert src.is_file(),'linear near-radix multiplication implementation missing'
checks=misses=0;rng=random.Random(14477)
with tempfile.TemporaryDirectory() as td:
 d=Path(td);s=d/'test.S';s.write_text(src.read_text().replace('.hidden kru_radix144',''));o=d/'test.o';so=d/'test.so';subprocess.run(['as','--64','-o',o,s],check=True);subprocess.run(['ld','-shared','-o',so,o],check=True);f=C.CDLL(str(so)).kru_radix144;f.argtypes=[P,P,P,C.c_size_t];f.restype=C.c_int
 assert f(None,None,None,0)==0
 for n in [2,3,4,7,8,16,17,33,64,129,512,513,1024,4096,16384]:
  R=1<<(64*n)
  for c in [1,2,3,17,MASK,rng.randrange(1,1<<64)]:
   for val in [0,1,R-1,rng.randrange(R)]:
    x=R-c;y=val;a=(U*n)(*[(x>>(64*i))&MASK for i in range(n)]);b=(U*n)(*[(y>>(64*i))&MASK for i in range(n)]);out=(U*(2*n+2))(*([0xdeadcafe]*(2*n+2)));p=C.cast(C.byref(out,8),P)
    for swap in (0,1):
     assert f(b,a,p,n)==1 if swap else f(a,b,p,n)==1
     want=x*y;assert all(p[i]==((want>>(64*i))&MASK) for i in range(2*n)),(n,c,val,swap)
     assert out[0]==out[-1]==0xdeadcafe;checks+=1
  # Predicate can fail at any high limb without writing even one output byte.
  for index in [1,n//2,n-1]:
   a=(U*n)(*([MASK]*n));b=(U*n)(*([1]*n));a[index]^=1;out=(U*(2*n))(*([77]*(2*n)));before=bytes(out)
   assert f(a,b,out,n)==0 and bytes(out)==before;misses+=1
 result=dict(full_products=checks,near_misses=misses,seed=14477,failures=[]);(ROOT/'evidence/r144/radix.json').write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result))
