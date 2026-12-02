#!/usr/bin/env python3
"""Development-only matched R76/R77/GCC/Clang scalar-evolution benchmark.

GCC/Clang compile ONLY the benchmark host, never Kru. A frozen R76 SSA binary
provides the previous compiler's output for identical Kru source input.
"""
from pathlib import Path
import subprocess, tempfile, statistics, json, platform
root=Path(__file__).resolve().parents[2]
source=b'pub fn main(n:u64)->u64 {var sum:=0u64;var i:=0u64;while i<n{sum+=i;i+=1u64}ret sum}\n'
def run(args,inp=None):
 p=subprocess.run([str(a) for a in args],input=inp,check=True,capture_output=True)
 return p.stdout
hir=run([root/'compiler/prebuilt/kru-source37.elf','--typed'],source)
with tempfile.TemporaryDirectory(prefix='kru-r77-bench-') as td:
 td=Path(td)
 elfs={}
 for label,path in [('R76',root/'tests/r77/r76-ssa37.elf'),('R77',root/'compiler/prebuilt/kru-ssa37.elf')]:
  ssa=run([path],hir)
  mach=run([path],ssa)
  elf=run([root/'compiler/prebuilt/kru-machine37.elf'],mach)
  dest=td/(label+'.elf');dest.write_bytes(elf);elfs[label]=dest
 results={'workload':'u64 sum of loop index for 500 calls, 10,000 nominal iterations each','source':source.decode(),'host_cpu':platform.processor(),'host_platform':platform.uname()._asdict(),'trials':13,'kru_image_sizes':{k:v.stat().st_size for k,v in elfs.items()},'measurements':{}}
 for compiler in ('gcc','clang'):
  host=td/(compiler+'.host')
  run([compiler,'-O2','-fno-lto','-o',host,root/'benchmarks/r77/native_compare.c'])
  raw=run([host,elfs['R76'],elfs['R77'],500,10000]).decode()
  rows=[]
  for line in raw.splitlines():
   trial,fn,ms=line.split(',')
   rows.append({'trial':int(trial),'variant':('Kru R76','Kru R77',compiler+' -O2')[int(fn)],'ms':float(ms)})
  results['measurements'][compiler]={'median_ms':{label:statistics.median(item['ms'] for item in rows if item['variant']==label) for label in ('Kru R76','Kru R77',compiler+' -O2')},'samples':rows}
 out=root/'benchmarks/results/r77/latest_comparison.json'
 out.parent.mkdir(parents=True,exist_ok=True)
 out.write_text(json.dumps(results,indent=2)+'\n')
 print(json.dumps({k:v['median_ms'] for k,v in results['measurements'].items()},indent=2))
