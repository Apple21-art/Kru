#!/usr/bin/env python3
"""Unchanged public library APIs, dependent integer stream, complete checksum.
Reference C uses defined unsigned arithmetic and zero guards before CLZ/CTZ.
"""
from pathlib import Path
import argparse,ctypes as C,json,mmap,os,platform,random,statistics,struct,subprocess,tempfile,time
from rotates import stats
ROOT=Path(__file__).resolve().parents[2];MASK64=(1<<64)-1

def operation(kind,x,w):
 if kind=='popcount':return x.bit_count()
 if kind=='clz':return w-x.bit_length()
 if kind=='ctz':return (x&-x).bit_length()-1 if x else w
 return int.from_bytes(x.to_bytes(w//8,'little'),'big')

def main():
 ap=argparse.ArgumentParser();ap.add_argument('--baseline-root',type=Path,required=True);ap.add_argument('--trials',type=int,default=15);ap.add_argument('--iterations',type=int,default=1000000);ap.add_argument('--output',type=Path,default=ROOT/'evidence/r138/bitops_benchmarks.json');a=ap.parse_args();assert a.trials>=5;rng=random.Random(138);cases={};keep=[]
 versions={cc:subprocess.check_output([cc,'--version'],text=True).splitlines()[0] for cc in ('gcc','clang')}
 with tempfile.TemporaryDirectory(prefix='kru-r138-bench-') as td:
  d=Path(td)
  for w in (32,64):
   ty=f'u{w}';mask=(1<<w)-1;mult=1664525 if w==32 else 6364136223846793005;add=1013904223 if w==32 else 1442695040888963407
   for kind in ('popcount','clz','ctz','bswap'):
    name=f'{kind}{w}';text=f'use std::math::{ty}::bitops::{kind} as operation;\npub fn main(seed:{ty})->u64{{var x:=seed;var s:=0u64;var i:=0;while i<{a.iterations}{{x=x*{mult}{ty}+{add}{ty};s+=cast<u64>(operation(x));i+=1}}ret s^cast<u64>(x)}}'
    argument='x';suffix='' if w==32 else 'll';expr=f'__builtin_popcount{suffix}(x)' if kind=='popcount' else f'(x?__builtin_{kind}{suffix}(x):{w})' if kind in ('clz','ctz') else f'__builtin_bswap{w}(x)';rt=f'uint{w}_t' if kind=='bswap' else 'uint32_t'
    ctext=f'#include <stdint.h>\nstatic {rt} operation(uint{w}_t x){{return {expr};}}\nuint64_t kernel(uint{w}_t x){{uint64_t s=0;for(uint32_t i=0;i<{a.iterations}u;i++){{x=x*UINT{w}_C({mult})+UINT{w}_C({add});s+=operation(x);}}return s^(uint64_t)x;}}\n'
    src=d/(name+'.kru');src.write_text(text);c=d/(name+'.c');c.write_text(ctext);funcs={};bins={};roots={'R137':a.baseline_root,'R138':ROOT};compile_samples={k:[] for k in roots};ct=C.c_uint32 if w==32 else C.c_uint64
    for k,root in roots.items():
     out=d/(name+k+'.elf');subprocess.run([root/'kru','fast-build',src,out],capture_output=True,check=True,timeout=15);bins[k]=out;b=out.read_bytes();off=0x209+struct.unpack_from('<i',b,0x205)[0]
     mem=mmap.mmap(-1,len(b),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC);mem.write(b);keep.append(mem);funcs[k]=C.CFUNCTYPE(C.c_uint64,ct)(C.addressof(C.c_char.from_buffer(mem))+off)
    for cc in ('gcc','clang'):
     for opt in ('-O0','-O2','-O3'):
      lib=d/(name+cc+opt+'.so');subprocess.run([cc,opt,'-shared','-fPIC',c,'-o',lib],capture_output=True,check=True);dll=C.CDLL(str(lib));keep.append(dll);f=dll.kernel;f.argtypes=[ct];f.restype=C.c_uint64;funcs[cc+opt]=f
    x=12345;s=0
    for i in range(a.iterations):x=(x*mult+add)&mask;s=(s+operation(kind,x,w))&MASK64
    expected=s^x;samples={k:[] for k in funcs}
    for k,f in funcs.items():assert f(12345)==expected,(name,k,'warmup',f(12345),expected)
    for trial in range(a.trials):
     order=list(funcs);rng.shuffle(order)
     for k in order:
      start=time.perf_counter_ns();got=funcs[k](12345);elapsed=(time.perf_counter_ns()-start)/1e6;assert got==expected,(name,k,got,expected);samples[k].append(elapsed)
    for trial in range(a.trials):
     order=list(roots);rng.shuffle(order)
     for k in order:
      start=time.perf_counter_ns();subprocess.run([roots[k]/'kru','fast-build',src,d/'compile.elf'],capture_output=True,check=True,timeout=15);compile_samples[k].append((time.perf_counter_ns()-start)/1e6)
    audits=[]
    for k,path in bins.items():
     if k!='R138':continue
     report=d/(k+'.audit.json');subprocess.run(['python3',ROOT/'tools/development/audit_x86.py',path,'--json',report],capture_output=True,check=True);audits+=json.loads(report.read_text())['audits']
    cases[name]={'runtime':{k:stats(v) for k,v in samples.items()},'compile':{k:stats(v) for k,v in compile_samples.items()},'elf_bytes':{k:v.stat().st_size for k,v in bins.items()},'source':text,'reference_c':ctext,'expected_full_width':expected,'decoder_audits':audits}
    print(name,{k:round(statistics.median(v),3) for k,v in samples.items()},flush=True)
 result={'iterations':a.iterations,'trials':a.trials,'compiler_versions':versions,'host':{'platform':platform.platform(),'cpu':next(l.split(':',1)[1].strip() for l in Path('/proc/cpuinfo').read_text().splitlines() if l.startswith('model name')),'affinity':sorted(os.sched_getaffinity(0))},'cases':cases,'method':'unchanged public library API on both Kru versions, random/interleaved mapped native calls after warmup; complete checksum checked vs independent Python and six GCC/Clang configs; runtime excludes process launch; warm files/shared host; compile includes launch/publication; within-run bootstrap intervals only'}
 a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n')
if __name__=='__main__':main()
