#!/usr/bin/env python3
"""Development-only GCC/Clang -O2 matched scalar reference, never production build."""
from pathlib import Path
import ctypes as C
import json, mmap, random, statistics, struct, subprocess, tempfile, time
ROOT=Path(__file__).resolve().parents[2]
source='''fn work(a:u64,b:u64,n:u64)->u64 {
 var sum:=0u64
 var i:=0u64
 while i<n {
  let p:=a*b
  sum+=p
  i+=1u64
 }
 ret sum
}
pub fn main(n:u64)->u64 { ret work(7u64,9u64,n) }
'''
with tempfile.TemporaryDirectory(prefix='kru-r70-matched-') as temp:
    temp=Path(temp)
    kru_src=temp/'work.kru';kru_src.write_text(source)
    sub=subprocess.run([str(ROOT/'kru'),'build',str(kru_src),str(temp/'kru.elf')],cwd=ROOT,capture_output=True)
    if sub.returncode:raise RuntimeError(sub.stderr)
    blob=(temp/'kru.elf').read_bytes();assert blob[0x204]==0xe8
    pos=0x209+struct.unpack_from('<i',blob,0x205)[0]
    mem=mmap.mmap(-1,len(blob),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC);mem.write(blob)
    fn=C.CFUNCTYPE(C.c_uint64,C.c_uint64)(C.addressof(C.c_char.from_buffer(mem))+pos)
    cases={'Kru R70':fn}
    libraries=[]
    for compiler in ('gcc','clang'):
        path=temp/(compiler+'.so')
        subprocess.run([compiler,'-O2','-fPIC','-shared','-o',str(path),str(ROOT/'benchmarks/r70/reference.c')],check=True)
        lib=C.CDLL(str(path));libraries.append(lib)
        f=lib.kru_matched;f.argtypes=[C.c_uint64];f.restype=C.c_uint64
        cases[compiler.upper()+' -O2']=f
    rng=random.Random(7070)
    for name,fn in cases.items():
        for x in [0,1,2,11,1000000,0xffffffffffffffff]:
            assert fn(x)==(63*x)&((1<<64)-1),(name,x)
    samples={name:[] for name in cases}
    for _ in range(31):
        order=list(cases);rng.shuffle(order)
        for name in order:
            t0=time.perf_counter_ns();result=cases[name](1000000)
            assert result==63000000
            samples[name].append((time.perf_counter_ns()-t0)/1e6)
    data={'source':'benchmarks/r70/reference.c, identical modular integer algorithm and loop semantics to generated Kru source; clang/gcc can optimize more aggressively',
          'method':'31 randomized interleaved calls, 1,000,000 nominal loop iterations, in-process ctypes invocation per sample; after optimization sub-microsecond timing is call-overhead dominated',
          'comparisons':{name:{'median_ms':statistics.median(v),'samples_ms':v} for name,v in samples.items()}}
    dst=ROOT/'docs/verification/r70/matched-gcc-clang.json';dst.write_text(json.dumps(data,indent=2)+'\n')
    print({name:round(d['median_ms'],7) for name,d in data['comparisons'].items()})
