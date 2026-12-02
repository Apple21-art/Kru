#!/usr/bin/env python3
"""Independent Python polynomial oracle, exact writes and input preservation."""
from pathlib import Path
import ctypes as C,random,json,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[2];U=C.c_uint64;P=C.POINTER(U);Z=C.c_size_t
rng=random.Random(145);checks=0;signs={0:0,1:0}
with tempfile.TemporaryDirectory() as td:
 d=Path(td);src=d/'observe.S';obj=d/'eval.o';so=d/'eval.so'
 src.write_text((ROOT/'runtime/math52/eval145.S').read_text()+'\n.global eval_observe\n.set eval_observe,kru_eval3_145\n.section .note.GNU-stack,"",@progbits\n')
 subprocess.run(['as','--64','-o',obj,src],check=True);subprocess.run(['ld','-shared','-o',so,obj],check=True)
 l=C.CDLL(str(so));f=l.eval_observe;f.argtypes=[P,Z,Z,P,C.c_int];f.restype=C.c_int
 for k in list(range(1,35))+[63,64,65,127,128,129,170,171,172,341,342,1024,8192]:
  for missing in (0,1,2):
   n=3*k-missing
   if n<2*k:continue
   for mode in range(8):
    mask=(1<<(64*n))-1
    v=mask if mode==0 else 0 if mode==1 else 1 if mode==2 else 1<<(64*n-1) if mode==3 else rng.getrandbits(64*n)
    if mode==4:v=((1<<(64*k))-1)<<(64*k) # negative P(-1)
    a=(U*n)(*[(v>>(64*i))&((1<<64)-1) for i in range(n)]);before=bytes(a)
    parts=[(v>>(64*k*i))&((1<<(64*k))-1) for i in range(3)]
    for point in (-1,1,2):
     want=parts[0]+point*parts[1]+point*point*parts[2]
     o=(U*(k+4))(*([0x123456789abcdef0]*(k+4)));p=C.cast(C.byref(o,8),P)
     sign=f(a,n,k,p,point);actual=int.from_bytes(C.string_at(p,(k+2)*8),'little')
     assert actual==abs(want) and sign==(want<0),(n,k,mode,point,sign,want,actual)
     assert o[0]==o[-1]==0x123456789abcdef0 and bytes(a)==before
     checks+=1;signs[sign]+=1
result=dict(exact_polynomial_checks=checks,signs=signs,seed=145,failures=[])
(ROOT/'evidence/r145/evaluator.json').write_text(json.dumps(result,indent=2)+'\n');print(result)
