#!/usr/bin/env python3
"""Development-only matched kernel-family batch benchmark. No host deps in Kru build."""
from pathlib import Path
import subprocess,ctypes as C,mmap,struct,statistics as S,random,time,json,platform,hashlib
R=Path(__file__).resolve().parents[2]
F=R/'compiler/prebuilt/kru-source37.elf';OLD=R/'tests/r78/r77-ssa37.elf';NEW=R/'compiler/prebuilt/kru-ssa37.elf';M=R/'compiler/prebuilt/kru-machine37.elf'
def stage(exe,data,args=()):
 p=subprocess.run([str(exe),*args],input=data,capture_output=True,timeout=15)
 assert p.returncode==0,(exe,p.stderr[:100])
 return p.stdout
def runtime(elf):
 base=0x209+struct.unpack_from('<i',elf,0x205)[0]
 assert elf[base:base+8]==bytes.fromhex('48 c7 c0 00 00 00 00 c3')
 mem=mmap.mmap(-1,len(elf),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC);mem.write(elf)
 fn=C.CFUNCTYPE(C.c_uint64,C.c_uint64,C.c_uint64,C.c_uint64)(C.addressof(C.c_char.from_buffer(mem))+base+8)
 return mem,fn
results={};n=18000;reps=500;a=17;b=23
for family,expr in [('affine','a*i+b'),('scale','i*a'),('offset','b+i')]:
 src=f'fn calc(n:u64,a:u64,b:u64)->u64 {{ var sum:=0u64;var i:=0u64;while i<n {{sum+={expr};i+=1u64}}ret sum }}\npub fn main()->i32 {{ret 0}}\n'
 hir=stage(F,src.encode(),('--typed',));fns={};memories=[];sizes={}
 for name,path in [('R77',OLD),('R78',NEW)]:
  ssa=stage(path,hir);elf=stage(M,stage(path,ssa))
  mem,fn=runtime(elf);memories.append(mem);fns[name]=fn;sizes[name]=len(elf)
 expect=(a*n*(n-1)//2+b*n) if family=='affine' else (a*n*(n-1)//2 if family=='scale' else n*(n-1)//2+b*n)
 for fn in fns.values():assert fn(n,a,b)==expect%(1<<64)
 samples={k:[] for k in fns};rng=random.Random(78)
 for _ in range(13):
  keys=list(fns);rng.shuffle(keys)
  for key in keys:
   fun=fns[key];start=time.perf_counter_ns();sink=0
   for _ in range(reps):sink^=fun(n,a,b)
   assert sink==0
   samples[key].append((time.perf_counter_ns()-start)/1e6)
 results[family]={'median_ms':{k:S.median(v) for k,v in samples.items()},'raw_ms':samples,'elf_bytes':sizes}
 print(family,results[family]['median_ms'],'ELF',sizes,flush=True)
 for mem in memories:mem.close()
(R/'docs/verification/r78/families.json').write_text(json.dumps({'revision':'R78','cpu':platform.processor(),'calls':reps,'n':n,'families':results},indent=2)+'\n')
