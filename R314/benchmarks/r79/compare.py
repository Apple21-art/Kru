#!/usr/bin/env python3
"""Offline, matched native runtime and complete-CLI compilation comparisons.
Uses Python only as an external test harness; no production dependency.
"""
from pathlib import Path
import ctypes as C, hashlib, json, mmap, platform, random, shutil, statistics, struct, subprocess, tempfile, time
R=Path(__file__).resolve().parents[2]
OLD=Path('/mnt/data/Kru-R78-work') if Path('/mnt/data/Kru-R78-work').exists() else None
F=R/'compiler/prebuilt/kru-source37.elf'
M=R/'compiler/prebuilt/kru-machine37.elf'
STAGES={'R78':R/'tests/r79/r78-ssa37.elf','R79':R/'compiler/prebuilt/kru-ssa37.elf'}
SRC={
 'neutral_mul':'fn calc(n:u64,a:u64,b:u64)->u64 {var s:=0u64;var i:=0u64;while i<n {let z:=0u64;let o:=1u64;s+=((a*i)*o)+z;i+=1u64}ret s}\npub fn main()->i32{ret 0}\n',
 'self_xor':'fn calc(n:u64,a:u64,b:u64)->u64 {var s:=0u64;var i:=0u64;while i<n {let z:=i^i;s+=(z+a);i+=1u64}ret s}\npub fn main()->i32{ret 0}\n',
 'baseline_affine':'fn calc(n:u64,a:u64,b:u64)->u64 {var s:=0u64;var i:=0u64;while i<n {s+=a*i+b;i+=1u64}ret s}\npub fn main()->i32{ret 0}\n',
}
CSRC={
 'neutral_mul':'#include <stdint.h>\nuint64_t calc(uint64_t n,uint64_t a,uint64_t b){uint64_t s=0;for(uint64_t i=0;i<n;i++){uint64_t z=0,o=1;s+=((a*i)*o)+z;}return s;}\n',
 'self_xor':'#include <stdint.h>\nuint64_t calc(uint64_t n,uint64_t a,uint64_t b){uint64_t s=0;for(uint64_t i=0;i<n;i++){uint64_t z=i^i;s+=z+a;}return s;}\n',
 'baseline_affine':'#include <stdint.h>\nuint64_t calc(uint64_t n,uint64_t a,uint64_t b){uint64_t s=0;for(uint64_t i=0;i<n;i++){s+=a*i+b;}return s;}\n',
}

def stage(path,inp,args=()):
 p=subprocess.run([str(path),*args],input=inp,capture_output=True,timeout=15)
 if p.returncode:raise RuntimeError((path,p.returncode,p.stderr[:300]))
 return p.stdout

def entry(data):
 base=0x209+struct.unpack_from('<i',data,0x205)[0]
 assert data[base:base+8]==bytes.fromhex('48 c7 c0 00 00 00 00 c3')
 m=mmap.mmap(-1,len(data),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC)
 m.write(data)
 return m,C.CFUNCTYPE(C.c_uint64,C.c_uint64,C.c_uint64,C.c_uint64)(C.addressof(C.c_char.from_buffer(m))+base+8)

result={'revision':'R79','cpu':platform.processor(),'platform':platform.platform(),'runtime':{},'cli_compile':{},'limitations':['ctypes call overhead and shared host noise','warm OS page cache','R78 full CLI comparison requires local R78 checkout; native stage oracle is bundled']}
with tempfile.TemporaryDirectory(prefix='kru-r79-benchmark-') as temp:
 d=Path(temp)
 for family,s in SRC.items():
  hir=stage(F,s.encode(),('--typed',)); funcs={}; holders=[]; code={}
  for name,path in STAGES.items():
   if path is None or not path.exists():continue
   ssa=stage(path,hir);elf=stage(M,stage(path,ssa))
   mem,fn=entry(elf);holders.append(mem);funcs[name]=fn
   code[name]={'elf_bytes':len(elf),'sha256':hashlib.sha256(elf).hexdigest()}
  (d/'work.c').write_text(CSRC[family])
  for compiler in ('gcc','clang'):
   if not shutil.which(compiler):continue
   so=d/(family+'-'+compiler+'.so')
   subprocess.run([compiler,'-O2','-fPIC','-shared',str(d/'work.c'),'-o',str(so)],check=True)
   lib=C.CDLL(str(so));fn=lib.calc;fn.argtypes=[C.c_uint64]*3;fn.restype=C.c_uint64
   funcs[compiler+' -O2']=fn;holders.append(lib)
  n,a,b=(32000,37,19)
  expect={'neutral_mul':a*n*(n-1)//2,'self_xor':a*n,'baseline_affine':a*n*(n-1)//2+b*n}[family]%(1<<64)
  for name,f in funcs.items():assert f(n,a,b)==expect,(family,name,f(n,a,b),expect)
  samples={name:[] for name in funcs};rand=random.Random(0x791+len(family));reps=200
  for _ in range(15):
   keys=list(funcs);rand.shuffle(keys)
   for name in keys:
    fun=funcs[name];start=time.perf_counter_ns();check=0
    for x in range(reps):check^=fun(n,a,b)
    assert check==0
    samples[name].append((time.perf_counter_ns()-start)/1e6)
  result['runtime'][family]={'n':n,'calls':reps,'median_ms':{n:statistics.median(v) for n,v in samples.items()},'raw_ms':samples,'code':code}
  print('RUNTIME',family,result['runtime'][family]['median_ms'],flush=True)
  for h in holders:
   if isinstance(h,mmap.mmap):h.close()
 if OLD:
  source=d/'cli.kru';source.write_text(SRC['neutral_mul'])
  samples={'R78':[],'R79':[]};rand=random.Random(79)
  for _ in range(51):
   names=list(samples);rand.shuffle(names)
   for name in names:
    root=OLD if name=='R78' else R
    start=time.perf_counter_ns()
    p=subprocess.run([str(root/'kru'),'fast-build',str(source),str(d/(name+'.elf'))],cwd=root,capture_output=True,timeout=10)
    assert p.returncode==0,(name,p.stderr[:300])
    samples[name].append((time.perf_counter_ns()-start)/1e6)
  result['cli_compile']={'trials_per_version':51,'median_ms':{k:statistics.median(v) for k,v in samples.items()},'raw_ms':samples}
  print('CLI',result['cli_compile']['median_ms'],flush=True)
R.joinpath('docs/verification/r79').mkdir(parents=True,exist_ok=True)
(R/'docs/verification/r79/benchmarks.json').write_text(json.dumps(result,indent=2)+'\n')
