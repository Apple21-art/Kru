#!/usr/bin/env python3
"""GMP observer only, never a Kru build dependency. Complete output equality.
Full-width dense/carry-heavy/sparse/unequal and transform/regime boundaries.
"""
import ctypes as C,sys,random,json,time,hashlib
from pathlib import Path
R=Path(__file__).resolve().parents[2];U=C.c_uint64;P=C.POINTER(U);Z=C.c_size_t
l=C.CDLL(str(Path(sys.argv[1]).resolve()));f=l.kru_mp52_mul_lowmem;f.argtypes=[P,Z,P,Z,P,Z,P,Z];f.restype=C.c_int
q=l.kru_mp52_lowmem_scratch_limbs;q.argtypes=[Z,Z];q.restype=Z
g=C.CDLL('libgmp.so.10');gm=g.__gmpn_mul;gm.argtypes=[P,P,C.c_long,P,C.c_long];gm.restype=U
assert C.c_int.in_dll(g,'__gmp_bits_per_limb').value==64
rng=random.Random(146543);count=0;digest=hashlib.sha256();start=time.monotonic()
shapes=[(n,n) for n in [1023,1024,1025,2047,2048,2049,4095,4096,4097,8191,8192,8193,16383,16384,16385,20000,21503,21504,21505,32767,32768,32769,50000,65535,65536,65537,100000,131071,131072,131073,200000,262143,262144,262145,524289,1048577]]
shapes += [(n,n//ratio+1) for n in [1025,8193,20001,65537,131073,262145] for ratio in [2,3,4,8,16]]
shapes +=[(rng.randrange(1,12000),rng.randrange(1,12000)) for _ in range(64)]
for an,bn in shapes:
 for mode in range(3):
  def arr(n):
   if mode==0:return (U*n).from_buffer_copy(rng.randbytes(n*8))
   if mode==1:
    a=(U*n)(*([(1<<64)-1]*n));a[n//2]^=1 # defeats R-c shortcut, retains carry stress
    return a
   a=(U*n)();a[0]=rng.getrandbits(64);a[n//2]=1;a[n-1]=1<<63;return a
  a,b=arr(an),arr(bn);need=q(an,bn);s=(U*(need+2))();s[0]=s[-1]=0xbadbeef
  o=(U*(an+bn+2))();o[0]=o[-1]=0xcafef00d;out=C.cast(C.byref(o,8),P);work=C.cast(C.byref(s,8),P);gold=(U*(an+bn))()
  assert f(a,an,b,bn,out,an+bn,work,need)==0,(an,bn,mode)
  gm(gold,a,an,b,bn) if an>=bn else gm(gold,b,bn,a,an)
  assert C.string_at(out,(an+bn)*8)==bytes(gold),(an,bn,mode,'product')
  assert o[0]==o[-1]==0xcafef00d and s[0]==s[-1]==0xbadbeef,(an,bn,mode,'extent')
  digest.update(bytes(gold));count+=1
  if count%60==0:print(count,'full products checked',flush=True)
result=dict(products=count,distinct_shapes=len(shapes),max_operand_limbs=max(max(a,b) for a,b in shapes),seed=146543,elapsed_seconds=time.monotonic()-start,output_sha256=digest.hexdigest(),failures=[])
(R/'evidence/r146/large.json').write_text(json.dumps(result,indent=2)+'\n');print(result)
