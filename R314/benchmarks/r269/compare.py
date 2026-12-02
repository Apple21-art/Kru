#!/usr/bin/env python3
"""Paired compile latency; no unconditional universal-speedup claims."""
from pathlib import Path
import json, statistics, subprocess, tempfile, time
ROOT=Path(__file__).resolve().parents[2]
OLDER=Path(__import__('sys').argv[1]) if len(__import__('sys').argv)>1 else None
NEW=ROOT/'kru'
SAMPLES={
 'scalar':'fn main()->i32{ret 7;}',
 'local':'struct P{x:i32,y:i32}\nfn main()->i32{let p:=P{x:3,y:4};ret p.x+p.y;}',
 'parameter':'struct P{x:i32,y:i32}\nfn f(p:P)->i32{ret p.x+p.y;}fn main()->i32{let p:=P{x:3,y:4};ret f(p);}',
 'nominal_return':'struct P{x:i32}\nfn f()->P{ret P{x:7};}fn main()->i32{let p:=f();ret p.x;}',
 'composition':'struct P{x:i32}\nfn f(n:i32)->P{ret P{x:n+2};}fn g(p:P)->i32{ret p.x;}fn main()->i32{ret g(f(5));}',
 'loop':'fn main()->i32{var x:=0;var i:=0;while(i<7){x+=1;i+=1;}ret x;}',
}
def compile_(compiler,src,out):
 out.unlink(missing_ok=True)
 start=time.perf_counter_ns()
 p=subprocess.run([str(compiler),'ssa-wide-native',str(src),str(out)],capture_output=True,input=b'',timeout=10)
 elapsed=(time.perf_counter_ns()-start)/1e6
 if p.returncode or not out.exists(): raise RuntimeError((compiler,src.name,p.returncode,p.stderr[-200:]))
 return elapsed,out.read_bytes()
def main():
 with tempfile.TemporaryDirectory(prefix='kru-r269-bench-') as temp:
  d=Path(temp);result={}
  for title,source in SAMPLES.items():
   src=d/(title+'.kru');src.write_text(source+'\n'); out=d/(title+'.elf')
   names=['new'] if OLDER is None else ['old','new']
   cli={'old':OLDER,'new':NEW}
   timings={key:[] for key in names}
   versions={}
   for i in range(30):
    # Alternate order to reduce thermal / host load bias.
    order=names if i%2==0 else list(reversed(names))
    for n in order:
     t,b=compile_(cli[n],src,out)
     versions[n]=b
     if i>=5:timings[n].append(t)
   comparison=(versions['old']==versions['new']) if OLDER else None
   result[title]={'median_ms':{key:round(statistics.median(v),4) for key,v in timings.items()},
                  'byte_identical':comparison,'elf_size':len(versions['new'])}
  data={'description':'Five warmups + 25 paired wall-clock runs per compiler, interleaved by order. Subprocess overhead included.',
       'host':'current CI/runtime environment; not a controlled CPU-speed benchmark',
       'results':result}
  out=ROOT/'benchmarks/r269/paired.json'
  out.write_text(json.dumps(data,indent=2)+'\n')
  print(json.dumps(data,indent=2))
if __name__=='__main__':main()
