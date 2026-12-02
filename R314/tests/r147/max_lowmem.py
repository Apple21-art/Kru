#!/usr/bin/env python3
"""One full exact product at the accelerated N=2^24 bound; dev GMP oracle."""
import ctypes as C,sys,json,time
from pathlib import Path
R=Path(__file__).resolve().parents[2];U=C.c_uint64;P=C.POINTER(U);Z=C.c_size_t;n=1<<21
l=C.CDLL(str(Path(sys.argv[1]).resolve()));q=l.kru_mp52_lowmem_scratch_limbs;q.argtypes=[Z,Z];q.restype=Z
f=l.kru_mp52_mul_lowmem;f.argtypes=[P,Z,P,Z,P,Z,P,Z];f.restype=C.c_int
need=q(n,n);assert need==3*(1<<24)//2+512
assert l.kru_mp52_speed_isa()==1,'this maximum-transform observation requires AVX2 host'
a=(U*n)();b=(U*n)();C.memset(a,255,n*8);C.memset(b,255,n*8)
a[n//2]^=1;b[n//3]^=0x10000 # defeats structured shortcut
s=(U*(need+2))();s[0]=s[-1]=123;o=(U*(2*n+2))();o[0]=o[-1]=456
sp=C.cast(C.byref(s,8),P);op=C.cast(C.byref(o,8),P);gold=(U*(2*n))()
assert f(a,n,b,n,op,2*n,sp,need)==0
g=C.CDLL('libgmp.so.10');gm=g.__gmpn_mul_n;gm.argtypes=[P,P,P,C.c_long];gm(gold,a,b,n)
assert C.string_at(op,2*n*8)==bytes(gold),'max transform exact product'
assert s[0]==s[-1]==123 and o[0]==o[-1]==456
r=dict(operand_limbs=n,transform_length=1<<24,scratch_bytes=need*8,full_product='PASS',canaries='PASS',scope='single carry-heavy exact product at maximum accelerated transform; not benchmark')
(R/'evidence/r146/max-transform.json').write_text(json.dumps(r,indent=2)+'\n');print(r)
