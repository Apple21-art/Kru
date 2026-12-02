#!/usr/bin/env python3
"""R66 vs R67 paired native-kernel experiment (development only)."""
from pathlib import Path
import ctypes as C
import json
import mmap
import random
import statistics
import struct
import subprocess
import time
import tempfile

ROOT=Path(__file__).resolve().parents[1]
CASES={
 'chain_add': ('let x:=a; let y:=x; let z:=b; let t:=y+z; let q:=t; ret q', lambda i:i+7),
 'chain_mul': ('let x:=a; let y:=x; let z:=b; let t:=y*z; let q:=t; ret q', lambda i:i*7),
 'chain_identity': ('let x:=a; let y:=x; let z:=y; ret z', lambda i:i),
 'two_op_preserved': ('let x:=a+b; let y:=x*3u64; ret y', lambda i:(i+7)*3),
 'branch_preserved': ('if a<5u64 { ret b } ret a+b',lambda i:7 if i<5 else i+7),
}
def checked(program, data, argv=()):
 p=subprocess.run([str(program),*argv],input=data,capture_output=True)
 if p.returncode:raise RuntimeError(f'{program}: {p.returncode} {p.stderr[:300]!r}')
 return p.stdout

def compile_native(ssa_stage,hir):
 ssa=checked(ssa_stage,hir)
 machine=checked(ssa_stage,ssa)
 image=checked(ROOT/'build/bootstrap/kru-machine37.elf',machine)
 count,size=struct.unpack_from('<II',machine,8)
 calls=sum(machine[16+8*count+8*i]==5 for i in range(size))
 addr=0x209+struct.unpack_from('<i',image,0x205)[0]
 memory=mmap.mmap(-1,len(image),prot=7)
 memory.write(image)
 func=C.CFUNCTYPE(C.c_uint64,C.c_uint64)(C.addressof(C.c_char.from_buffer(memory))+addr)
 return memory,func,len(image),calls

ROOT.joinpath('docs/verification/r67').mkdir(exist_ok=True,parents=True)
result={'baseline':'Pinned R66 native SSA stage','candidate':'R67 native SSA stage',
        'trial_count':11,'iterations':1000000,'measurement':'warmed in-process loop, no per-call process spawn',
        'results':{},'notes':'Targeted pure integer kernels only, not universal speed or cold-start claims.'}
prev=bytes.fromhex((ROOT/'tests/r67/fixtures/r66-ssa37.elf.hex').read_text())
rng=random.Random(670067)
with tempfile.TemporaryDirectory(prefix='kru-r67-perf-') as d:
 baseline=Path(d)/'r66ssa';baseline.write_bytes(prev);baseline.chmod(0o755)
 for name,(body,model) in CASES.items():
  source=(f'fn f(a:u64,b:u64)->u64 {{ {body} }}\n'
           'pub fn main(n:u64)->u64 {var i:=0u64;var sum:=0u64;'
           'while i<n {sum=sum+f(i,7u64);i=i+1u64} ret sum}\n').encode()
  hir=checked(ROOT/'build/bootstrap/kru-source37.elf',source,['--typed'])
  old=compile_native(baseline,hir)
  new=compile_native(ROOT/'build/bootstrap/kru-ssa37.elf',hir)
  expected=sum(model(i) for i in range(1000)) & ((1<<64)-1)
  for item in (old,new):
   assert item[1](1000)==expected,(name,expected,item[1](1000))
   item[1](1000000)
  samples=[[],[]]
  for k in range(11):
   order=[0,1];rng.shuffle(order)
   for index in order:
    start=time.perf_counter_ns()
    (old,new)[index][1](1000000)
    samples[index].append((time.perf_counter_ns()-start)/1000000)
  med=[statistics.median(s) for s in samples]
  result['results'][name]={
    'r66_median_ms':med[0],'r67_median_ms':med[1], 'speedup':med[0]/med[1],
    'r66_machine_calls':old[3],'r67_machine_calls':new[3],
    'r66_image_bytes':old[2],'r67_image_bytes':new[2],
    'r66_samples_ms':samples[0],'r67_samples_ms':samples[1]}
  print(f'{name}: R66={med[0]:.4f} ms, R67={med[1]:.4f} ms, {med[0]/med[1]:.3f}x, CALL {old[3]}->{new[3]}',flush=True)
  del old,new
path=ROOT/'docs/verification/r67/paired-copy-inlining.json'
path.write_text(json.dumps(result,indent=2)+'\n')
print('Results:',path)
