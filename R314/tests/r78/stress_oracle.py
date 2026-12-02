#!/usr/bin/env python3
"""Developer-only 120k randomized full-width arithmetic calls, no historical loop execution.
This is *not* Kru Codex's 100k unique-program conformance gate.
"""
from pathlib import Path
import ctypes as C, mmap,struct,subprocess,random,hashlib,json
R=Path(__file__).resolve().parents[2];randomizer=random.Random(781218)
F=R/'compiler/prebuilt/kru-source37.elf';S=R/'compiler/prebuilt/kru-ssa37.elf';M=R/'compiler/prebuilt/kru-machine37.elf'
def stage(path,data,args=()):
 p=subprocess.run([str(path),*args],input=data,capture_output=True,timeout=15)
 assert p.returncode==0,(path,p.stderr[:200])
 return p.stdout
def norm(v,t):
 k=int(t[1:]);v &= (1<<k)-1
 return v-(1<<k) if t.startswith('i') and v&(1<<(k-1)) else v
count=0
for t in ('i32','u32','i64','u64'):
 arg={'i32':C.c_int32,'u32':C.c_uint32,'i64':C.c_int64,'u64':C.c_uint64}[t]
 for mode,expr in [('affine','a*i+b'),('scale','i*a'),('offset','b+i')]:
  src=f'fn calc(n:{t},a:{t},b:{t})->{t} {{ var s:=0{t};var i:=0{t};while i<n {{s+={expr};i+=1{t}}}ret s }}\npub fn main()->i32 {{ret 0}}\n'
  hir=stage(F,src.encode(),('--typed',));ir=stage(S,hir);elf=stage(M,stage(S,ir))
  base=0x209+struct.unpack_from('<i',elf,0x205)[0]
  assert elf[base:base+8]==bytes.fromhex('48 c7 c0 00 00 00 00 c3')
  mem=mmap.mmap(-1,len(elf),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC)
  mem.write(elf);f=C.CFUNCTYPE(arg,arg,arg,arg)(C.addressof(C.c_char.from_buffer(mem))+base+8)
  bits=int(t[1:]);sign= t.startswith('i')
  vals=[0,1,2,3,4,5,7,8,9,10,(1<<(bits-1))-1,(1<<bits)-1,(1<<(bits-1)),(1<<bits)-2]
  for z in range(10000):
   n=norm(vals[z] if z<len(vals) else randomizer.getrandbits(bits),t)
   a=norm(randomizer.getrandbits(bits),t)
   b=norm(randomizer.getrandbits(bits),t)
   m=max(n,0)
   tri=m*(m-1)//2
   exp=norm(a*tri+b*m if mode=='affine' else a*tri if mode=='scale' else tri+b*m,t)
   got=f(n,a,b)
   assert got==exp,(t,mode,n,a,b,got,exp)
   count+=1
  mem.close()
  print('PASS',t,mode,'10,000 full-width values',flush=True)
result={'revision':'R78','unique_programs':12,'full_width_calls':count,'seed':781218,
        'coverage':'independent Python modular arithmetic oracle, signed/unsigned 32/64, random n including near-max, random a,b'}
(R/'docs/verification/r78/stress.json').write_text(json.dumps(result,indent=2)+'\n')
print('R78 affine stress PASS',count)
