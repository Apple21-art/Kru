#!/usr/bin/env python3
"""Independent full-width add/sub, alias and poisoned-tail checks for native chains."""
from pathlib import Path
import ctypes as C,random,subprocess,tempfile,json
ROOT=Path(__file__).resolve().parents[2];U=C.c_uint64;P=C.POINTER(U);MASK=(1<<64)-1
with tempfile.TemporaryDirectory() as td:
 d=Path(td);src=ROOT/'benchmarks/r144/experiments/chains144.S'
 assert src.is_file(),'native carry-chain implementation is missing'
 obj=d/'chains.o';so=d/'chains.so';subprocess.run(['as','--64','-o',obj,src],check=True);subprocess.run(['ld','-shared','-o',so,obj],check=True)
 # Hidden helpers exported for test through aliases in an independent wrapper.
 wrapper=d/'wrapper.S';wrapper.write_text(src.read_text().replace('.hidden kru_add144','').replace('.hidden kru_sub144','').replace('.hidden kru_sum144',''))
 subprocess.run(['as','--64','-o',obj,wrapper],check=True);subprocess.run(['ld','-shared','-o',so,obj],check=True)
 lib=C.CDLL(str(so));add=lib.kru_add144;sub=lib.kru_sub144;add.argtypes=[P,P,C.c_size_t];sub.argtypes=[P,P,P,C.c_size_t]
 assert hasattr(lib,'kru_sum144'),'three-buffer carry chain is missing'
 summ=lib.kru_sum144;summ.argtypes=[P,P,P,C.c_size_t];summ.restype=U
 rng=random.Random(144);count=0
 add(None,None,0);sub(None,None,None,0)
 for n in list(range(1,65))+[127,128,129,511,512,513,1024,4096]:
  mod=1<<(64*n)
  for mode in range(8):
   x=mod-1 if mode==0 else 0 if mode==1 else rng.randrange(mod);y=1 if mode in (0,1) else rng.randrange(mod)
   a=(U*n)(*[(x>>(64*i))&MASK for i in range(n)]);b=(U*n)(*[(y>>(64*i))&MASK for i in range(n)]);o=(U*(n+1))(*([0xfeedbeef]*(n+1)))
   carry=summ(o,a,b,n);want=(x+y)%mod;assert carry==((x+y)//mod);assert all(o[i]==((want>>(64*i))&MASK) for i in range(n));assert o[n]==0xfeedbeef;count+=1
   sub(o,a,b,n);want=(x-y)%mod;assert all(o[i]==((want>>(64*i))&MASK) for i in range(n));assert o[n]==0xfeedbeef;count+=1
   sub(a,a,b,n);assert all(a[i]==((want>>(64*i))&MASK) for i in range(n));count+=1
   add(a,b,n);assert all(a[i]==((x>>(64*i))&MASK) for i in range(n));count+=1
 result=dict(arithmetic_checks=count,seed=144,failures=[]);(ROOT/'evidence/r144/chains.json').write_text(json.dumps(result,indent=2)+'\n');print(result)
