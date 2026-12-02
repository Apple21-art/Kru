#!/usr/bin/env python3
"""R258 configurable native SSA arena/hash regression; Python is the tester only.
Compile real compiler variants from GNU assembly, validate source output and
SSA graph export across profiles, and reject invalid capacities at assembly.
"""
from pathlib import Path
import subprocess,tempfile,hashlib
ROOT=Path(__file__).resolve().parents[2]
ASM=ROOT/'compiler/machine/wide179.S'

CASES={
 'scalar':('fn main()->i32 {ret 19;}\n',19),
 'branch':('fn main()->i32 {var x:i32=7;if x<2 {x=2;} else {x=31;} ret x;}\n',31),
 'loop':('fn main()->i32 {var x:i32=0;var i:i32=0;while i<103 {x=x+1;i=i+1;}ret x;}\n',103),
 'helper':('fn f(x:i32)->i32 {ret x+1;} fn main()->i32 {ret f(8);}\n',9),
 'many_records':('fn main()->i32 {var x:i32=0;'+('x=x+1;'*700)+'ret x%256;}\n',700%256),
}
PROFILES=[(131072,524288,16384),(262144,1048576,32768),(524288,2097152,65536)]

def run(*a,timeout=60):
 return subprocess.run([str(v) for v in a],cwd=ROOT,input=b'',capture_output=True,timeout=timeout)

def main():
 checks=0;elfs={};graphs={};filesizes=[]
 with tempfile.TemporaryDirectory(prefix='kru-r258-capacity-') as td:
  d=Path(td)
  for nodes,edges,budget in PROFILES:
   obj=d/f'compiler-{nodes}.o';compiler=d/f'compiler-{nodes}.elf'
   args=['as','--64','--defsym','KRU_MAX_FUNCTIONS=512','--defsym','KRU_MAX_INPUT_MIB=4',
         '--defsym','KRU_MAX_OUTPUT_MIB=8','--defsym','KRU_MAX_STRING_BYTES=32768',
         '--defsym','KRU_MAX_LOCALS=4096','--defsym',f'KRU_SSA_BUDGET_KIB={budget}',
         '--defsym',f'KRU_SSA_NODES={nodes}','--defsym',f'KRU_SSA_EDGES={edges}',
         '-I',ROOT,'-o',obj,ASM]
   p=run(*args);assert p.returncode==0,(nodes,p.stderr[-800:])
   p=run('ld','-s','-pie','--no-dynamic-linker','--build-id=none','-z','noexecstack','-o',compiler,obj)
   assert p.returncode==0,(nodes,p.stderr[-500:])
   filesizes.append(compiler.stat().st_size)
   for name,(source,expected) in CASES.items():
    src=d/(name+'.kru');src.write_text(source)
    out=d/f'{name}-{nodes}.elf'
    p=run(compiler,src,out)
    assert p.returncode==0,(name,nodes,p.stderr[-700:])
    r=run(out)
    assert (r.returncode,r.stdout,r.stderr)==(expected,b'',b''),(name,nodes,r)
    elfs[(nodes,name)]=hashlib.sha256(out.read_bytes()).hexdigest();checks+=1
    if name in ('branch','loop','helper'):
     ssa=d/f'{name}-{nodes}.ssa'
     p=run(compiler,src,ssa,'--emit-ssa')
     assert p.returncode==0,(name,nodes,'SSA',p.stderr[-700:]);checks+=1
     graphs[(nodes,name)]=hashlib.sha256(ssa.read_bytes()).hexdigest()
  for name in CASES:
   assert len({elfs[(nodes,name)] for nodes,_,_ in PROFILES})==1,(name,'ELFs differ')
   checks+=1
  for name in ('branch','loop','helper'):
   assert len({graphs[(nodes,name)] for nodes,_,_ in PROFILES})==1,(name,'SSAs differ')
   checks+=1
  assert len(set(filesizes))==1,filesizes;checks+=1
  for field,value in [('KRU_SSA_NODES',0),('KRU_SSA_NODES',200000),('KRU_SSA_NODES',1048576),
                      ('KRU_SSA_EDGES',0),('KRU_SSA_EDGES',999999),('KRU_SSA_EDGES',4194304)]:
   o=d/f'invalid-{field}-{value}.o'
   p=run('as','--64','--defsym',f'{field}={value}','-I',ROOT,'-o',o,ASM)
   assert p.returncode!=0 and not o.exists(),(field,value,p.returncode);checks+=1
  print(f'R258 SSA CAPACITY PASS: {checks} checks, {len(PROFILES)} assembly profiles, compiler={filesizes[0]} bytes')
if __name__=='__main__':main()
