#!/usr/bin/env python3
"""R292 full-invocation measurements, not isolated backend kernel numbers."""
from pathlib import Path
import json
import os
import statistics
import subprocess
import tempfile
import time
ROOT=Path(__file__).resolve().parents[2]
REPEATS=40

def quantile(values,p):
 x=sorted(values)
 return x[min(len(x)-1,int((len(x)-1)*p))]

def bench(name,command,source,out):
 samples=[]
 for i in range(REPEATS):
  out.unlink(missing_ok=True)
  t=time.perf_counter_ns()
  p=subprocess.run([str(x) for x in command],cwd=ROOT,stdout=subprocess.PIPE,stderr=subprocess.PIPE,timeout=10)
  elapsed=(time.perf_counter_ns()-t)/1e6
  if p.returncode or not out.exists():
   raise RuntimeError((name,i,p.returncode,p.stderr[-300:]))
  samples.append(elapsed)
 record={'median_ms':round(statistics.median(samples),3),
         'p95_ms':round(quantile(samples,.95),3),
         'min_ms':round(min(samples),3),
         'max_ms':round(max(samples),3),
         'elf_bytes':out.stat().st_size,'iterations':REPEATS}
 return record

def main():
 with tempfile.TemporaryDirectory(prefix='kru-r292-bench-') as t:
  d=Path(t)
  src=d/'dual.kru'
  src.write_text('fn main()->i64{var v:i64=2;let a:i32=getc();let b:i32=getc();if a>b{v=v+5;}else{v=v+8;}ret v;}\n')
  out=d/'binary.elf'
  commands={
   'production_default':['./kru','build',src,out],
   'production_ir32':['./kru','wide-native',src,out],
   'r291_raw_eight_byte_output':['sh',ROOT/'tools/experimental/r291/build_source.sh',src,out],
   'r292_standard_process_exit':['sh',ROOT/'tools/experimental/r292/build_source.sh',src,out],
   'r292_unified_auto':['sh',ROOT/'tools/experimental/r292/unified_build.sh',src,out],
  }
  results={'release':'R292','host':{'platform':'Linux x86-64','scope':'complete command invocation, frontend plus child processes where applicable'},
           'iterations_per_path':REPEATS,'paths':{}}
  for name,args in commands.items():
   results['paths'][name]=bench(name,args,src,out)
   # One additional complete-command sample with GNU time. This is a
   # process-tree high-water mark, not just emitter working-set bytes.
   if Path('/usr/bin/time').exists():
    out.unlink(missing_ok=True)
    rss_file=d/(name+'.rss')
    probe=subprocess.run(['/usr/bin/time','-f','%M','-o',str(rss_file),*[str(a) for a in args]],
                         cwd=ROOT,capture_output=True,timeout=15)
    if probe.returncode==0:
     results['paths'][name]['peak_rss_kib_one_run']=int(rss_file.read_text().strip())
  (ROOT/'R292-Benchmark-Results.json').write_text(json.dumps(results,indent=2,sort_keys=True)+'\n')
  for name,v in results['paths'].items():
   print(f"{name:<27}: {v['median_ms']:7.3f} ms median | {v['p95_ms']:7.3f} ms p95 | {v['elf_bytes']:>5} bytes ELF | RSS sample {v.get('peak_rss_kib_one_run','?')} KiB")
  print('R292 benchmarking measured command latency; no generated-code speedup claim')
if __name__=='__main__':main()
