#!/usr/bin/env python3
"""Compiled Kru ABI isqrt comparison. No process-launch time in kernel batches.
Same seeded full-width inputs, allocation/setup outside timing, checked checksum.
"""
from pathlib import Path
import ctypes as C, hashlib,json,math,mmap,os,random,statistics,struct,subprocess as S,time
R=Path(__file__).resolve().parents[3]
D=R/'build/r160-isqrt';D.mkdir(parents=True,exist_ok=True)
E=R/'evidence/r160/isqrt';E.mkdir(parents=True,exist_ok=True)
keep=[]
def kernel(module):
 p=D/(module.replace('::','_')+'.kru');out=p.with_suffix('.elf')
 p.write_text(f'use std::{module} as root;\npub fn main(seed:u64)->u64{{ret root::isqrt(seed)}}\n' if 'disc160' in module else f'use std::{module} as root;\npub fn main(seed:u64)->u64{{ret root(seed)}}\n')
 S.run([R/'kru','fast-build',p,out],check=True,capture_output=True)
 blob=out.read_bytes();off=0x209+struct.unpack_from('<i',blob,0x205)[0]
 mem=mmap.mmap(-1,len(blob),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC);mem.write(blob);keep.append(mem)
 f=C.CFUNCTYPE(C.c_uint64,C.c_uint64)(C.addressof(C.c_char.from_buffer(mem))+off)
 return f,dict(bytes=len(blob),sha256=hashlib.sha256(blob).hexdigest(),source=p.read_text(),code_offset=off)
# Baseline R159 standard-library code is copied as a source fixture, never
# overwritten. Candidate is genuinely compiled from the new Kru source module.
base=(R/'benchmarks/r160/isqrt/r159.kru').read_text()
legacy=D/'legacy.kru';legacy.write_text(base+'\npub fn main(seed:u64)->u64{ret math::u64::isqrt(seed)}\n')
exe=D/'legacy.elf';S.run([R/'kru','fast-build',legacy,exe],check=True,capture_output=True)
blob=exe.read_bytes();off=0x209+struct.unpack_from('<i',blob,0x205)[0]
mem=mmap.mmap(-1,len(blob),prot=7);mem.write(blob);keep.append(mem)
old=C.CFUNCTYPE(C.c_uint64,C.c_uint64)(C.addressof(C.c_char.from_buffer(mem))+off)
new,meta=kernel('math::u64::isqrt')
legacy_meta=dict(bytes=len(blob),sha256=hashlib.sha256(blob).hexdigest(),source=legacy.read_text(),code_offset=off)
# This development C driver only times calls to actual Kru machine code.
(D/'batch.c').write_text('''#include <stdint.h>\n#include <time.h>\ntypedef uint64_t(*fn)(uint64_t);\nuint64_t batch(fn f,const uint64_t*x,uint64_t n,uint64_t reps,uint64_t*out){struct timespec a,b;uint64_t s=0;clock_gettime(CLOCK_MONOTONIC_RAW,&a);for(uint64_t r=0;r<reps;r++)for(uint64_t i=0;i<n;i++)s+=f(x[i]);clock_gettime(CLOCK_MONOTONIC_RAW,&b);*out=s;return (uint64_t)(b.tv_sec-a.tv_sec)*1000000000+b.tv_nsec-a.tv_nsec;}\n''')
S.run(['gcc','-O2','-shared','-fPIC',D/'batch.c','-o',D/'batch.so'],check=True)
l=C.CDLL(str(D/'batch.so'));l.batch.argtypes=[C.c_void_p,C.c_void_p,C.c_uint64,C.c_uint64,C.c_void_p];l.batch.restype=C.c_uint64
rng=random.Random(160160);xs=[0,1,2,3,4,15,16,17,(1<<64)-1]+[rng.getrandbits(64) for _ in range(4096)]
for x in xs:
 want=math.isqrt(x)
 assert old(x)==new(x)==want,(x,old(x),new(x),want)
rows=[];raw=[]
for name,values in [('small',list(range(1,1025))),('u32',[rng.getrandbits(32) for _ in range(1024)]),('u64',[rng.getrandbits(64) for _ in range(1024)]),('squares',[x*x for x in [rng.getrandbits(32) for _ in range(1024)]])]:
 arr=(C.c_uint64*len(values))(*values);check=C.c_uint64();s=sum(map(math.isqrt,values))&((1<<64)-1)
 reps=100;samples={k:[] for k in ['old','new','aa']}
 for trial in range(9):
  order=['old','new','aa'];rng.shuffle(order)
  for key in order:
   f=old if key=='old' else new
   t=l.batch(f,arr,len(values),reps,C.byref(check));assert check.value==(s*reps)&((1<<64)-1)
   ns=t/(len(values)*reps);samples[key].append(ns);raw.append(dict(case=name,trial=trial,method=key,ns_per_call=ns,reps=reps))
 med={k:statistics.median(v) for k,v in samples.items()};rows.append(dict(case=name,median_ns=med,speedup=med['old']/med['new'],aa_ratio=med['aa']/med['new']))
report=dict(status='PASS',oracle_checks=len(xs)*2,metadata=dict(cpu=next(x.split(':')[1].strip() for x in Path('/proc/cpuinfo').read_text().splitlines() if x.startswith('model name')),affinity=sorted(os.sched_getaffinity(0)),timer='CLOCK_MONOTONIC_RAW native batch; direct ABI; no process startup',candidate=meta,baseline=legacy_meta,baseline_scope='R159 binary-search u64 isqrt; actual source compiled by unchanged Kru toolchain',limitation='single host descriptive medians; no confidence interval; A/A retained; all four prespecified domains retained'),rows=rows,raw=raw)
(E/'comparison.json').write_text(json.dumps(report,indent=2)+'\n')
print(json.dumps({k:v for k,v in report.items() if k not in ['raw','metadata']}))
