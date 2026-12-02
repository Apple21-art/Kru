#!/usr/bin/env python3
"""Independent recursive phase-extent model vs the iterative native query."""
from pathlib import Path
import ctypes as C,random,json,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[2];MASK=(1<<64)-1;rng=random.Random(145145);count=0
def extent(n,toom4):
 if n<=16:return 0
 if n<512:
  q=n-n//2+1;return 4*q+extent(q,toom4)
 if n<toom4:
  e=(n+2)//3+2;return 12*e+extent(e,toom4)
 e=(n+3)//4+2;p=2*e+2
 return max(7*p+4*e+extent(e,toom4),11*p)
with tempfile.TemporaryDirectory() as td:
 for family in ('math52','bigint53'):
  obj=Path(td)/(family+'.o');so=obj.with_suffix('.so');subprocess.run([ROOT/'kru',family+'-object',obj],capture_output=True,check=True);subprocess.run(['ld','-shared','-o',so,obj],check=True)
  f=C.CDLL(str(so)).kru_mp52_scratch_limbs;f.argtypes=[C.c_size_t];f.restype=C.c_size_t
  for n in list(range(10000))+[rng.randrange(1<<60) for _ in range(10000)]+[(1<<60)-17,(1<<60)-16,(1<<60)-1,1<<60,MASK]:
   wanted=0 if n<=32 or n>MASK//16-16 else extent(n,MASK if family=='math52' else 4096)
   if wanted>MASK//8:wanted=0
   actual=f(n);assert actual==wanted,(family,n,actual,wanted)
   assert actual<=16*n if n<=MASK//16 else actual==0
   count+=1
result=dict(native_query_checks=count,seed=145145,failures=[]);(ROOT/'evidence/r145/workspace-model.json').write_text(json.dumps(result,indent=2)+'\n');print(result)
