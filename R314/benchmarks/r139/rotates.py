#!/usr/bin/env python3
"""Matched modulo-safe rotates; old/new Kru plus six GCC/Clang configurations."""
import argparse,ctypes as C,hashlib,json,mmap,os,platform,random,statistics,struct,subprocess,tempfile,time
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
def stats(xs):
 rng=random.Random(135);m=sorted(statistics.median(rng.choices(xs,k=len(xs))) for _ in range(2000))
 return {'samples_ms':xs,'median_ms':statistics.median(xs),'median_bootstrap_95_ms':[m[49],m[1949]]}
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--baseline-root',type=Path,required=True);ap.add_argument('--trials',type=int,default=15);ap.add_argument('--iterations',type=int,default=10000000);ap.add_argument('--output',type=Path,default=ROOT/'evidence/r139/rotates_benchmarks.json');a=ap.parse_args();assert a.trials>=5;rng=random.Random(135);rs={};keep=[]
 with tempfile.TemporaryDirectory(prefix='kru-r139-bench-') as td:
  d=Path(td)
  for w in (32,64):
   ty=f'u{w}';mask=(1<<w)-1
   for dynamic in (False,True):
    name=f'{ty}_'+('dynamic' if dynamic else 'constant');setup=f'let n:=(x^cast<{ty}>(i))&{w-1}{ty};' if dynamic else f'let n:=13{ty};';old=f'(x<<n)|(x>>((0{ty}-n)&{w-1}{ty}))'
    sources={};funcs={};sizes={};binaries={};compiles={}
    for label,root,intrinsic in [('R138 intrinsic',a.baseline_root,True),('R139 expression',ROOT,False),('R139 intrinsic',ROOT,True)]:
     expr=f'rotl{w}(x,n)' if intrinsic else old
     text=f'pub fn main(seed:{ty})->{ty}{{var x:=seed;var i:=0;while i<{a.iterations}{{{setup}x=({expr})^1234567{ty};i+=1}}ret x}}'
     src=d/(label.replace(' ','_')+'.kru');out=src.with_suffix('.elf');src.write_text(text)
     p=subprocess.run([root/'kru','fast-build',src,out],capture_output=True,timeout=10);assert p.returncode==0,(label,p.stderr)
     image=out.read_bytes();offset=0x209+struct.unpack_from('<i',image,0x205)[0]
     mem=mmap.mmap(-1,len(image),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC);mem.write(image);keep.append(mem)
     ct=C.c_uint32 if w==32 else C.c_uint64;funcs[label]=C.CFUNCTYPE(ct,ct)(C.addressof(C.c_char.from_buffer(mem))+offset);sizes[label]=len(image);sources[label]=text;binaries[label]=out;compiles[label]={'root':str(root),'source':str(src),'samples_ms':[]}
    c=d/'ref.c';n='(x^i)&'+str(w-1) if dynamic else '13'
    ctext=f'#include <stdint.h>\nuint{w}_t kernel(uint{w}_t x){{for(uint32_t i=0;i<{a.iterations}u;i++){{uint{w}_t n={n};x=((x<<n)|(x>>((0u-n)&{w-1}u)))^1234567u;}}return x;}}\n';c.write_text(ctext)
    versions={}
    for cc in ('gcc','clang'):
     versions[cc]=subprocess.check_output([cc,'--version'],text=True).splitlines()[0]
     for opt in ('-O0','-O2','-O3'):
      lib=d/(name+'-'+cc+opt+'.so');p=subprocess.run([cc,opt,'-shared','-fPIC',c,'-o',lib],capture_output=True,timeout=15);assert p.returncode==0,(cc,opt,p.stderr)
      dll=C.CDLL(str(lib));keep.append(dll);fn=dll.kernel;fn.argtypes=[ct];fn.restype=ct;funcs[cc+opt]=fn
    x=12345
    for i in range(a.iterations):
     n=((x^i)&(w-1)) if dynamic else 13;x=(((x<<n)|(x>>((-n)&(w-1))))&mask)^1234567
    samples={key:[] for key in funcs};expected=x
    for key,fn in funcs.items():assert fn(12345)==expected,(name,key,'warmup')
    for _ in range(a.trials):
     order=list(funcs);rng.shuffle(order)
     for key in order:
      t=time.perf_counter_ns();got=funcs[key](12345);ms=(time.perf_counter_ns()-t)/1e6;assert got==expected,(name,key,got,expected);samples[key].append(ms)
    for _ in range(a.trials):
     order=list(compiles);rng.shuffle(order)
     for key in order:
      rec=compiles[key];t=time.perf_counter_ns();p=subprocess.run([Path(rec['root'])/'kru','fast-build',rec['source'],d/'measured'],capture_output=True,timeout=10);assert p.returncode==0,p.stderr;rec['samples_ms'].append((time.perf_counter_ns()-t)/1e6)
    audits=[]
    for key,out in binaries.items():
     if key.startswith('R139'):
      p=subprocess.run(['python3',ROOT/'tools/development/audit_x86.py',out,'--json',d/'audit.json'],capture_output=True);assert p.returncode==0,(key,p.stderr);audits+=json.loads((d/'audit.json').read_text())['audits'] if 'audits' in json.loads((d/'audit.json').read_text()) else [json.loads((d/'audit.json').read_text())]
    rs[name]={'runtime':{k:stats(v) for k,v in samples.items()},'compile':{k:stats(v['samples_ms']) for k,v in compiles.items()},'elf_bytes':sizes,'expected_full_width':expected,'kru_sources':sources,'reference_c':ctext,'decoder_audits':audits}
    print(name,{k:round(statistics.median(v),3) for k,v in samples.items()},flush=True)
 result={'trials':a.trials,'iterations':a.iterations,'compiler_versions':versions,'host':{'platform':platform.platform(),'cpu':next(l.split(':',1)[1].strip() for l in Path('/proc/cpuinfo').read_text().splitlines() if l.startswith('model name')),'affinity':sorted(os.sched_getaffinity(0))},'cases':rs,'method':'randomized interleaved runtime calls, one warmup, complete result checked vs exact integer model; warm files; mapped native functions exclude process launch; compile includes process launch and publication; shared host, bootstrap intervals are within-run only'}
 a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n')
if __name__=='__main__':main()
