#!/usr/bin/env python3
"""Development-only paired R65/R66 in-process benchmark, using first-party compiler stages.

Example:
  python3 benchmarks/r66_inlining.py --baseline-zip /path/to/Kru-R65-*.zip
No host compiler is used to build Kru; Python is solely a benchmark oracle.
"""
from pathlib import Path
import argparse
import ctypes as C
import json
import mmap
import random
import statistics
import struct
import subprocess
import tempfile
import time
import zipfile

ROOT=Path(__file__).resolve().parents[1]
p=argparse.ArgumentParser()
p.add_argument('--baseline-zip',required=True,type=Path)
p.add_argument('--trials',type=int,default=13)
p.add_argument('--rounds',type=int,default=1000000)
p.add_argument('--json',type=Path,default=ROOT/'docs/verification/r66/inline-paired.json')
a=p.parse_args()
assert a.trials>=5 and 1000<=a.rounds<=10000000
CASES={
 'pure_add':('fn f(a:u64,b:u64)->u64 {ret a+b}',lambda i: i+7),
 'pure_mul':('fn f(a:u64,b:u64)->u64 {ret a*b}',lambda i: i*7),
 'multi_op_not_inlined':('fn f(a:u64,b:u64)->u64 {let t:=a+b;ret t*3u64}',lambda i:(i+7)*3),
 'branch_not_inlined':('fn f(a:u64,b:u64)->u64 {if a<5u64 {ret b} ret a+b}',lambda i:7 if i<5 else i+7),
}
def run(exe,data,args=()):
    return subprocess.run([str(exe),*args],input=data,capture_output=True,check=True).stdout

def generated(stage,machine,hir):
    ssa=run(stage,hir)
    mir=run(stage,ssa)
    nf,ni=struct.unpack_from('<II',mir,8)
    ops=[mir[16+nf*8+8*j] for j in range(ni)]
    img=run(machine,mir)
    entry=0x209+struct.unpack_from('<i',img,0x205)[0]
    mem=mmap.mmap(-1,len(img),prot=7)
    mem.write(img)
    fn=C.CFUNCTYPE(C.c_uint64,C.c_uint64)(C.addressof(C.c_char.from_buffer(mem))+entry)
    return mem,fn,len(img),ops.count(5)

subprocess.run([str(ROOT/'kru'),'native-bootstrap'],check=True,cwd=ROOT,stdout=subprocess.DEVNULL)
with zipfile.ZipFile(a.baseline_zip) as zipped, tempfile.TemporaryDirectory(prefix='kru-r66-inlining-') as temp:
    base=Path(temp)/'ssa65.elf'
    base.write_bytes(bytes.fromhex(zipped.read('Kru/compiler/ssa/ssa37.elf.hex').decode()))
    base.chmod(0o755)
    stage=[base,ROOT/'build/bootstrap/kru-ssa37.elf']
    machine=ROOT/'build/bootstrap/kru-machine37.elf'
    report={
       'baseline':'R65 pinned native SSA compiler stage from supplied release ZIP',
       'candidate':'R66 pinned native SSA compiler stage',
       'measurement':'in-process native code; warmed 1,000,000-loop iteration (no per-call process spawn)',
       'trials':a.trials,'rounds':a.rounds,'seed':660066,'results':{},
       'warning':'targeted microbenchmarks, not whole-program improvement or compiler build latency',
    }
    rng=random.Random(660066)
    for name,(definition,model) in CASES.items():
        source=(definition+'\npub fn main(n:u64)->u64 {var i:=0u64;var sum:=0u64;'
                'while i<n {sum=sum+f(i,7u64);i=i+1u64} ret sum}\n').encode()
        hir=run(ROOT/'build/bootstrap/kru-source37.elf',source,args=['--typed'])
        builds=[generated(x,machine,hir) for x in stage]
        want=sum(model(i) for i in range(1000)) & ((1<<64)-1)
        for _,fn,_,_ in builds:
            assert fn(1000)==want,(name,fn(1000),want)
            fn(a.rounds)
        samples=[[],[]]
        for _ in range(a.trials):
            order=[0,1]; rng.shuffle(order)
            for i in order:
                t0=time.perf_counter_ns()
                builds[i][1](a.rounds)
                samples[i].append((time.perf_counter_ns()-t0)/1e6)
        med=list(map(statistics.median,samples))
        report['results'][name]={
          'R65_median_ms':med[0], 'R66_median_ms':med[1], 'speedup':med[0]/med[1],
          'R65_image_bytes':builds[0][2],'R66_image_bytes':builds[1][2],
          'R65_machine_call_instructions':builds[0][3],'R66_machine_call_instructions':builds[1][3],
          'R65_samples_ms':samples[0],'R66_samples_ms':samples[1]}
        print(f'{name}: R65={med[0]:.4f} ms R66={med[1]:.4f} ms ({med[0]/med[1]:.3f}x), CALL {builds[0][3]} -> {builds[1][3]}',flush=True)
        del builds
    a.json.parent.mkdir(exist_ok=True,parents=True)
    a.json.write_text(json.dumps(report,indent=2)+'\n')
    print('Raw paired report:',a.json)
