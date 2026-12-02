#!/usr/bin/env python3
"""Developer-only R77/R78/GCC/Clang O2/O3 and CLI timing evidence.
Compiler outputs are direct executable functions; Python overhead is present
in *all* ctypes batches, so very small timings are only lower bounds.
"""
import os,subprocess,tempfile,time,random,ctypes as C,struct,mmap,json,hashlib,statistics as S,platform
from pathlib import Path
R=Path(__file__).resolve().parents[2]; OLDROOT=Path('/mnt/data/Kru-R77-work')
# Baseline assets are shipped in release; use frozen SSA stage independent of checkout.
F=R/'compiler/prebuilt/kru-source37.elf';OLD=R/'tests/r78/r77-ssa37.elf';NEW=R/'compiler/prebuilt/kru-ssa37.elf';M=R/'compiler/prebuilt/kru-machine37.elf'
SOURCE='''fn calc(n:u64,a:u64,b:u64)->u64 {
 var sum:=0u64
 var i:=0u64
 while i<n {sum+=a*i+b;i+=1u64}
 ret sum
}
pub fn main()->i32 {ret 0}
'''
C_SOURCE='''#include <stdint.h>
__attribute__((visibility("default"),noinline))
uint64_t calc(uint64_t n,uint64_t a,uint64_t b){
 uint64_t sum=0;
 for(uint64_t i=0;i<n;i++)sum+=a*i+b;
 return sum;
}
'''
def stage(exe,bytes_,args=()):
 p=subprocess.run([str(exe),*args],input=bytes_,stdout=subprocess.PIPE,stderr=subprocess.PIPE,timeout=15)
 if p.returncode:raise RuntimeError(str(exe)+repr(p.stderr[:200]))
 return p.stdout

def entry(data):
 base=0x209+struct.unpack_from('<i',data,0x205)[0]
 assert data[base:base+8]==bytes.fromhex('48 c7 c0 00 00 00 00 c3')
 m=mmap.mmap(-1,len(data),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC);m.write(data)
 return m,C.CFUNCTYPE(C.c_uint64,C.c_uint64,C.c_uint64,C.c_uint64)(C.addressof(C.c_char.from_buffer(m))+base+8)

hir=stage(F,SOURCE.encode(),('--typed',));binaries={};native_memory=[];functions={}
for label,ssa in [('R77',OLD),('R78',NEW)]:
 ir=stage(ssa,hir);elf=stage(M,stage(ssa,ir));binaries[label]={'elf_bytes':len(elf),'sha256':hashlib.sha256(elf).hexdigest()}
 mem,fn=entry(elf);native_memory.append(mem);functions[label]=fn
with tempfile.TemporaryDirectory(prefix='kru-r78-bench-') as tmp:
 tmp=Path(tmp);(tmp/'kernel.c').write_text(C_SOURCE)
 for compiler in ('gcc','clang'):
  for level in ('O2','O3'):
   label=compiler+'-'+level
   if not __import__('shutil').which(compiler):continue
   so=tmp/(label+'.so')
   subprocess.run([compiler,'-'+level,'-fPIC','-shared','-o',str(so),str(tmp/'kernel.c')],check=True)
   lib=C.CDLL(str(so));fun=lib.calc;fun.argtypes=[C.c_uint64]*3;fun.restype=C.c_uint64
   functions[label]=fun
 loops=18000; a=17;b=23; repetitions=500
 expected=(a*loops*(loops-1)//2+b*loops)%(1<<64)
 for label,fun in functions.items():
  assert fun(loops,a,b)==expected,(label,fun(loops,a,b),expected)
 rnd=random.Random(788)
 for label,fn in functions.items():
  for _ in range(4):fn(loops,a,b)
 samples={label:[] for label in functions}
 # interleaved 13 trials x 500 invocations; Python-to-native boundary present for all
 for trial in range(13):
  names=list(functions);rnd.shuffle(names)
  for name in names:
   fn=functions[name]
   start=time.perf_counter_ns();check=0
   for _ in range(repetitions):check ^= fn(loops,a,b)
   elapsed=(time.perf_counter_ns()-start)/1e6
   assert check==0
   samples[name].append(elapsed)
 print('runtime medians in ms', {x:round(S.median(y),6) for x,y in samples.items()},flush=True)
 # CLI compare old and new releases end to end. Both are native drivers.
 (tmp/'source.kru').write_text(SOURCE)
 cli_samples={'R77':[],'R78':[]}
 rnd=random.Random(778)
 for trial in range(24):
  names=list(cli_samples);rnd.shuffle(names)
  for name in names:
   root=OLDROOT if name=='R77' else R
   proc=[str(root/'kru'),'fast-build',str(tmp/'source.kru'),str(tmp/(name+'.elf'))]
   start=time.perf_counter_ns();p=subprocess.run(proc,cwd=root,stdout=subprocess.PIPE,stderr=subprocess.PIPE,timeout=10)
   if p.returncode:raise RuntimeError((name,p.stderr[:200]))
   cli_samples[name].append((time.perf_counter_ns()-start)/1e6)
 print('compile CLI medians ms', {x:round(S.median(y),6) for x,y in cli_samples.items()},flush=True)
 result={'revision':'R78','measurement':'13 randomized interleaved batches, 500 in-process native calls each; 24 paired CLI builds','environment':{'cpu':platform.processor(),'machine':platform.machine(),'system':platform.system(),'os_page_cache':'warm','note':'Python ctypes call boundary and shared-host scheduling overhead present in runtime medians'},'workload':{'loop_iterations_per_call':loops,'calls_per_trial':repetitions,'args':[a,b],'formula':'a*n*(n-1)/2+b*n mod 2^64'},'runtime_ms':{'median':{n:S.median(v) for n,v in samples.items()},'raw':samples},'cli_build_ms':{'median':{n:S.median(v) for n,v in cli_samples.items()},'raw':cli_samples},'native_binaries':binaries}
 (R/'docs/verification/r78/benchmarks.json').write_text(json.dumps(result,indent=2)+'\n')
