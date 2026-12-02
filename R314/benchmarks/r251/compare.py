#!/usr/bin/env python3
"""R250/R251 cold subprocess compile-time comparison (6 warmups + 30 samples).
Every sample includes process startup and ELF generation, with shuffled mode
ordering. Unsupported configurations are omitted, never treated as zero cost.
"""
from pathlib import Path
import json, random, statistics, subprocess, tempfile, time
import argparse
p=argparse.ArgumentParser()
p.add_argument('--r250-baseline',type=Path,required=True)
p.add_argument('--output',type=Path,default=Path(__file__).with_name('timings.json'))
a=p.parse_args()
root=Path(__file__).resolve().parents[2]
old=a.r250_baseline.resolve()
assert old.is_file(),old
configs=[('R250 SSA-wide',old,'ssa-wide-native'),('R251 SSA-wide',root/'kru','ssa-wide-native'),('R250 regular build',old,'build'),('R251 regular build',root/'kru','build')]
cases={
  'tiny':'fn main()->i32 {ret 19;}\n',
  'recursive':'fn f(n:i32)->i32 {if n==0 {ret 0;} ret 1+f(n-1);} fn main()->i32 {ret f(8);}\n',
  'branch merge':'fn main()->i32 {var x:i32=2; if x==2 {x=9;} else {x=15;} ret x;}\n',
  'loop accumulator':'fn main()->i32 {var s:i32=0; for i in 0..50 {s=s+i;} ret s;}\n',
  'sqrt':'fn main()->i32 {ret sqrt64(float64(64))==float64(8);}\n',
  'console':'fn main()->i32 {puts("R251");ret 0;}\n',
  'buffer view':'fn main()->i32 {var b:buffer=buf(4);set(b,2,55);var v:buffer=subbuf(b,1,3);ret get(v,1);}\n',
}
results={}
rng=random.Random(251)
with tempfile.TemporaryDirectory(prefix='kru-r251-bench-') as temp:
 d=Path(temp)
 for case,source in cases.items():
  src=d/(case.replace(' ','_')+'.kru');src.write_text(source)
  supported=[]; rejected={}
  for key,kru,mode in configs:
   dst=d/(case.replace(' ','_')+'-probe-'+key.replace(' ','_')+'.elf')
   proc=subprocess.run([str(kru),mode,str(src),str(dst)],capture_output=True,timeout=20)
   if proc.returncode==0 and dst.is_file(): supported.append((key,kru,mode))
   else:
    error=proc.stderr.decode(errors='replace')
    if 'unable to read pinned file for SHA-256 verification' in error:
     rejected[key]='R250 extracted driver failed its pinned-file verification (not a language feature rejection)'
    else:
     rejected[key]='compiler rejected source or failed to create ELF; see exit code '+str(proc.returncode)
  data={key:[] for key,*_ in supported}
  for i in range(36):
   choices=supported.copy();rng.shuffle(choices)
   for key,kru,mode in choices:
    dst=d/(case.replace(' ','_')+'-'+key.replace(' ','_')+'.elf');dst.unlink(missing_ok=True)
    start=time.perf_counter_ns()
    p=subprocess.run([str(kru),mode,str(src),str(dst)],capture_output=True,timeout=20)
    elapsed=(time.perf_counter_ns()-start)/1e6
    if p.returncode or not dst.is_file(): raise RuntimeError(f'{case}, {key}: {p.stderr[:300]!r}')
    if i>=6:data[key].append(elapsed)
  results[case]={'measurements':{k:{'median_ms':round(statistics.median(v),4), 'p95_ms':round(sorted(v)[int(.95*(len(v)-1))],4), 'runs':len(v)} for k,v in data.items()},'unsupported':rejected}
print(json.dumps(results,indent=2))
a.output.write_text(json.dumps({'method':'6 warmups + 30 samples per supported configuration, shuffled, wall-clock subprocess including startup and ELF output, Python host timer','caveat':'The original R250 public driver did not pass pinned-file verification after relocating only its binaries; its build measurements are therefore unavailable, not zero and not unsupported-language claims.', 'cases':results},indent=2)+'\n')
