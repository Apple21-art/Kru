#!/usr/bin/env python3
"""Developer-only paired in-process scalar-loop test, GCC/Clang reference optional."""
from pathlib import Path
import ctypes as C, mmap, struct, subprocess, tempfile, time, statistics, json, random, hashlib, platform
ROOT=Path(__file__).resolve().parents[2]
FRONT=ROOT/'compiler/prebuilt/kru-source37.elf'
OLD=ROOT/'tests/r76/r75-ssa37.elf'
NEW=ROOT/'compiler/prebuilt/kru-ssa37.elf'
MACH=ROOT/'compiler/prebuilt/kru-machine37.elf'
def run(path, data, *args):
 p=subprocess.run([str(path),*args],input=data,stdout=subprocess.PIPE,stderr=subprocess.PIPE)
 assert p.returncode==0,(str(path),p.stderr[:300]);return p.stdout
def native(data):
 assert data[0x204]==0xe8
 e=0x209+struct.unpack_from('<i',data,0x205)[0]
 mm=mmap.mmap(-1,len(data),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC)
 mm.write(data)
 fn=C.CFUNCTYPE(C.c_uint64,C.c_uint64)(C.addressof(C.c_char.from_buffer(mm))+e)
 return mm,fn
random.seed(76)
trials=13;calls_per_trial=100;n=50000
results={'revision':'R76','method':'interleaved in-process function calls, no process startup included','cpu':platform.processor(),'trials':trials,'calls_per_trial':calls_per_trial,'n':n,'workloads':{}}
for kind in ('add','mul'):
 if kind=='add':
  x='a+i'; expected=lambda n: (2*(7*n+n*(n-1)//2))&((1<<64)-1)
  cstmt='uint64_t x=a+i;uint64_t y=a+i;'
 else:
  x='p*q'
  # calculate expected independently by direct arithmetic
  expected=lambda n: (2*sum(((7+i)*(i+3)) for i in range(n)))&((1<<64)-1)
  cstmt='uint64_t x=(a+i)*(i+3);uint64_t y=(a+i)*(i+3);'
 src=(f'fn work(a:u64,n:u64)->u64{{var sum:=0u64;var i:=0u64;while i<n{{'+('let p:=a+i;let q:=i+3u64;' if kind=='mul' else '')+f'let x:={x};let y:={x};sum+=x;sum+=y;i+=1u64}}ret sum}}\n'
      f'pub fn main(n:u64)->u64{{ret work(7u64,n)}}\n')
 hir=run(FRONT,src.encode(),'--typed')
 b=[run(st,hir) for st in (OLD,NEW)]
 assert (b[0]!=b[1])==(kind=='mul'),f'{kind} unexpected CSE decision'
 images=[run(MACH,run(st,ssa)) for st,ssa in zip((OLD,NEW),b)]
 mems=[native(im) for im in images]
 ct=C.c_uint64
 funcs={'R75':mems[0][1],'R76':mems[1][1]}
 for cc in ('gcc','clang'):
  with tempfile.TemporaryDirectory() as td:
   path=Path(td);(path/'bench.c').write_text('#include <stdint.h>\n__attribute__((noinline)) uint64_t bench(uint64_t n){uint64_t a=7,sum=0;for(uint64_t i=0;i<n;i++){'+cstmt+'sum+=x;sum+=y;}return sum;}\n')
   p=subprocess.run([cc,'-O2','-fPIC','-shared','-o',str(path/'bench.so'),str(path/'bench.c')],capture_output=True)
   assert p.returncode==0,(cc,p.stderr)
   lib=C.CDLL(str(path/'bench.so')); fn=lib.bench;fn.argtypes=[ct];fn.restype=ct
   # dlopen holds a reference to the mapped library after tempdir removal
   funcs[cc]=fn
   if cc=='gcc':gcc_lib=lib
   else:clang_lib=lib
  assert funcs[cc](n)==expected(n),(cc,kind)
 for key,fn in funcs.items():
  for v in (0,1,2,123,1000,n):assert fn(v)==expected(v),(kind,key,v)
  fn(n)  # warm
 samples={key:[] for key in funcs}
 keys=list(funcs)
 for k in range(trials):
  if k%2:keys.reverse()
  for label in keys:
   f=funcs[label];chk=0
   t=time.perf_counter_ns()
   for j in range(calls_per_trial): chk^=f(n)
   ms=(time.perf_counter_ns()-t)/1e6
   assert chk==0
   samples[label].append(ms)
 metrics={key:statistics.median(samples[key]) for key in samples}
 results['workloads'][kind]={'ssa_changed':b[0]!=b[1],'size_bytes':dict(zip(('R75','R76'),map(len,images))),'median_ms':metrics,'samples_ms':samples}
 print(kind, metrics,flush=True)
 for mm,fn in mems:mm.close()
(ROOT/'docs/verification/r76').mkdir(parents=True,exist_ok=True)
(ROOT/'docs/verification/r76/benchmark.json').write_text(json.dumps(results,indent=2)+'\n')
