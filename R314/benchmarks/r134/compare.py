#!/usr/bin/env python3
"""Interleaved native kernel and CLI benchmarks; independent GCC reference.
No reference compiler is ever used by Kru compilation. Full raw samples kept.
"""
import argparse,ctypes as C,hashlib,json,mmap,os,platform,random,shutil,statistics,struct,subprocess,tempfile,time
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
def stats(xs):
 r=random.Random(134);meds=[statistics.median(r.choices(xs,k=len(xs))) for _ in range(2000)];meds.sort()
 return {'samples_ms':xs,'median_ms':statistics.median(xs),'bootstrap_median_95_ms':[meds[49],meds[1949]],'min_ms':min(xs),'max_ms':max(xs)}
def native(image):
 off=0x209+struct.unpack_from('<i',image,0x205)[0]
 mem=mmap.mmap(-1,len(image),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC);mem.write(image)
 return mem,C.CFUNCTYPE(C.c_int32,C.c_int32)(C.addressof(C.c_char.from_buffer(mem))+off)
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--baseline-root',type=Path,required=True);ap.add_argument('--trials',type=int,default=15);ap.add_argument('--iterations',type=int,default=2000000);ap.add_argument('--output',type=Path,default=ROOT/'evidence/r134/benchmarks.json');a=ap.parse_args()
 assert a.trials>=5 and a.iterations>0
 rng=random.Random(134);records={};roots={'R133':a.baseline_root.resolve(),'R134':ROOT};keep=[];loaded=[]
 with tempfile.TemporaryDirectory(prefix='kru-r134-bench-') as td:
  d=Path(td)
  for op,den,name in [('/',7,'signed_div7'),('%',7,'signed_rem7'),('/',1000,'signed_div1000')]:
   src=d/(name+'.kru');src.write_text(f'pub fn main(seed:i32)->i32{{var x:=seed;var i:=0;while i<{a.iterations}{{x=(x*1664525i32+1013904223i32){op}{den}i32;i+=1}}ret x}}')
   funcs={};sizes={};buildsamples={key:[] for key in roots}
   for key,root in roots.items():
    out=d/(name+key+'.elf');subprocess.run([root/'kru','fast-build',src,out],capture_output=True,check=True,timeout=10)
    mem,fn=native(out.read_bytes());keep.append(mem);funcs[key]=fn;sizes[key]=len(out.read_bytes())
   # C explicitly maps modulo-u32 products to signed i32 without signed overflow.
   c=d/(name+'.c');c.write_text('#include <stdint.h>\n#include <limits.h>\n#include <string.h>\nint32_t kernel(int32_t x){for(uint32_t i=0;i<'+str(a.iterations)+'u;i++){uint32_t u=(uint32_t)x*1664525u+1013904223u;int32_t z;memcpy(&z,&u,sizeof z);x=(int32_t)(z'+op+str(den)+');}return x;}\n')
   if shutil.which('gcc'):
    for opt in ('-O0','-O2','-O3'):
     lib=d/(name+opt+'.so');subprocess.run(['gcc',opt,'-shared','-fPIC',c,'-o',lib],capture_output=True,check=True)
     dll=C.CDLL(str(lib));loaded.append(dll);fn=dll.kernel;fn.argtypes=[C.c_int32];fn.restype=C.c_int32;funcs['gcc'+opt]=fn
   x=12345
   for _ in range(a.iterations):
    z=(x*1664525+1013904223)&0xffffffff
    if z>=1<<31:z-=1<<32
    q=abs(z)//den*(-1 if z<0 else 1);x=q if op=='/' else z-q*den
   expected=x
   samples={key:[] for key in funcs}
   for key,fn in funcs.items():assert fn(12345)==expected,(name,key,'warmup mismatch')
   for _ in range(a.trials):
    order=list(funcs);rng.shuffle(order)
    for key in order:
     t=time.perf_counter_ns();got=funcs[key](12345);elapsed=(time.perf_counter_ns()-t)/1e6
     assert got==expected,(name,key,got,expected);samples[key].append(elapsed)
   for _ in range(a.trials):
    order=list(roots);rng.shuffle(order)
    for key in order:
     t=time.perf_counter_ns();subprocess.run([roots[key]/'kru','fast-build',src,d/'compile.out'],capture_output=True,check=True,timeout=10)
     buildsamples[key].append((time.perf_counter_ns()-t)/1e6)
   records[name]={'runtime':{k:stats(v) for k,v in samples.items()},'compile':{k:stats(v) for k,v in buildsamples.items()},'elf_bytes':sizes,'expected_full_i32':expected,'source':src.read_text(),'reference_c':c.read_text()}
   print(name,{k:round(statistics.median(v),3) for k,v in samples.items()},'ms',flush=True)
  cli={}
  for length in (0,1024*1024,8*1024*1024):
   src=d/'comment.kru';src.write_bytes(b'//'+b'x'*length+b'\npub fn main()->i32{ret 0}\n');samples={key:[] for key in roots};hashes={}
   for _ in range(a.trials):
    order=list(roots);rng.shuffle(order)
    for key in order:
     t=time.perf_counter_ns();out=d/(key+'.out');subprocess.run([roots[key]/'kru','fast-build',src,out],capture_output=True,check=True,timeout=10);samples[key].append((time.perf_counter_ns()-t)/1e6);hashes[key]=hashlib.sha256(out.read_bytes()).hexdigest()
   assert len(set(hashes.values()))==1
   cli[str(length)]={key:stats(vals) for key,vals in samples.items()}
   print('comment bytes',length,{k:round(statistics.median(v),3) for k,v in samples.items()},'ms',flush=True)
 # Keep mmap backing while function pointers exist, then release references first.
 result={'trials':a.trials,'iterations':a.iterations,'host':{'platform':platform.platform(),'cpu':next((l.split(':',1)[1].strip() for l in Path('/proc/cpuinfo').read_text().splitlines() if l.startswith('model name')),'unknown'),'affinity':sorted(os.sched_getaffinity(0)),'cpu_quota':Path('/sys/fs/cgroup/cpu.max').read_text().strip()},'gcc_version':subprocess.check_output(['gcc','--version'],text=True).splitlines()[0] if shutil.which('gcc') else None,'clang':'unavailable' if not shutil.which('clang') else shutil.which('clang'),'kernels':records,'comment_builds':cli,'method':'randomized interleaving; 1 warmup per kernel; runtime calls mapped position-independent native function with SysV seed, excluding process start; compile includes process start and publication; warm filesystem; shared host; intervals are within-run bootstrap intervals, not cross-host guarantees'}
 a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n')
if __name__=='__main__':main()
