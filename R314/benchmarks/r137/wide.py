#!/usr/bin/env python3
"""Matched u64 shift/bitwise kernels; complete results, randomized mapped calls."""
from pathlib import Path
import argparse,ctypes as C,json,mmap,os,platform,random,statistics,struct,subprocess,tempfile,time
from rotates import stats
ROOT=Path(__file__).resolve().parents[2];MASK=(1<<64)-1
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--baseline-root',type=Path,required=True);ap.add_argument('--trials',type=int,default=15);ap.add_argument('--iterations',type=int,default=10000000);ap.add_argument('--output',type=Path,default=ROOT/'evidence/r137/wide_benchmarks.json');a=ap.parse_args();assert a.trials>=5;rng=random.Random(137);cases={};keep=[]
 versions={cc:subprocess.check_output([cc,'--version'],text=True).splitlines()[0] for cc in ('gcc','clang')}
 with tempfile.TemporaryDirectory(prefix='kru-r137-wide-') as td:
  d=Path(td)
  for name in ('xorshift64','dynamic_shifts64'):
   body='x=x^(x<<13u64);x=x^(x>>7u64);x=x^(x<<17u64);' if name=='xorshift64' else 'let n:=(x^cast<u64>(i))&63u64;x=((x<<n)^(x>>(63u64-n)))+(cast<u64>(i)^1234567u64);'
   text=f'pub fn main(seed:u64)->u64{{var x:=seed;var i:=0;while i<{a.iterations}{{{body}i+=1}}ret x}}'
   cbody='x^=x<<13;x^=x>>7;x^=x<<17;' if name=='xorshift64' else 'uint64_t n=(x^(uint64_t)i)&63;x=((x<<n)^(x>>(63-n)))+((uint64_t)i^1234567);'
   ctext=f'#include <stdint.h>\nuint64_t kernel(uint64_t x){{for(uint32_t i=0;i<{a.iterations}u;i++){{{cbody}}}return x;}}\n'
   src=d/(name+'.kru');src.write_text(text);c=d/(name+'.c');c.write_text(ctext);funcs={};bins={};compile_samples={k:[] for k in ('R136','R137')};roots={'R136':a.baseline_root,'R137':ROOT}
   for k,root in roots.items():
    out=d/(name+k+'.elf');subprocess.run([root/'kru','fast-build',src,out],capture_output=True,check=True);bins[k]=out;image=out.read_bytes();off=0x209+struct.unpack_from('<i',image,0x205)[0]
    mem=mmap.mmap(-1,len(image),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC);mem.write(image);keep.append(mem);funcs[k]=C.CFUNCTYPE(C.c_uint64,C.c_uint64)(C.addressof(C.c_char.from_buffer(mem))+off)
   for cc in ('gcc','clang'):
    for opt in ('-O0','-O2','-O3'):
     lib=d/(name+cc+opt+'.so');subprocess.run([cc,opt,'-shared','-fPIC',c,'-o',lib],capture_output=True,check=True);dll=C.CDLL(str(lib));keep.append(dll);f=dll.kernel;f.argtypes=[C.c_uint64];f.restype=C.c_uint64;funcs[cc+opt]=f
   x=12345
   for i in range(a.iterations):
    if name=='xorshift64':x^=(x<<13)&MASK;x^=x>>7;x^=(x<<17)&MASK
    else:n=(x^i)&63;x=(((x<<n)^(x>>(63-n)))+(i^1234567))&MASK
   expected=x;samples={k:[] for k in funcs}
   for k,f in funcs.items():assert f(12345)==expected,(name,k,'warmup')
   for trial in range(a.trials):
    order=list(funcs);rng.shuffle(order)
    for k in order:
     start=time.perf_counter_ns();got=funcs[k](12345);elapsed=(time.perf_counter_ns()-start)/1e6;assert got==expected,(name,k,got,expected);samples[k].append(elapsed)
   for trial in range(a.trials):
    order=list(roots);rng.shuffle(order)
    for k in order:
     start=time.perf_counter_ns();subprocess.run([roots[k]/'kru','fast-build',src,d/'compile.elf'],capture_output=True,check=True);compile_samples[k].append((time.perf_counter_ns()-start)/1e6)
   audits=[]
   for k,path in bins.items():
    report=d/(k+'.audit.json');subprocess.run(['python3',ROOT/'tools/development/audit_x86.py',path,'--json',report],capture_output=True,check=True);audits+=json.loads(report.read_text())['audits']
   cases[name]={'runtime':{k:stats(v) for k,v in samples.items()},'compile':{k:stats(v) for k,v in compile_samples.items()},'elf_bytes':{k:v.stat().st_size for k,v in bins.items()},'source':text,'reference_c':ctext,'expected_full_width':expected,'decoder_audits':audits}
   print(name,{k:round(statistics.median(v),3) for k,v in samples.items()},flush=True)
 result={'iterations':a.iterations,'trials':a.trials,'compiler_versions':versions,'host':{'platform':platform.platform(),'cpu':next(l.split(':',1)[1].strip() for l in Path('/proc/cpuinfo').read_text().splitlines() if l.startswith('model name')),'affinity':sorted(os.sched_getaffinity(0))},'cases':cases,'method':'randomized interleaved mapped native calls after warmup, exact Python integer result and six GCC/Clang configs; runtime excludes process launch; compilation includes launch/publication; warm files, shared host, bootstrap intervals within this run only'}
 a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n')
if __name__=='__main__':main()
