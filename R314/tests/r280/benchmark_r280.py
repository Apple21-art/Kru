#!/usr/bin/env python3
"""Offline medians. Whole compiler process, not an isolated pass."""
import json,statistics,subprocess,tempfile,time,random,os
from pathlib import Path
root=Path(__file__).resolve().parents[2]
cli=root/'.kru-current/kru';lower=root/'.kru-current/kru-phi-edge-lower'
cases={
'critical_join': '''struct P{x:i32,y:i32}
fn f(n:i32)->P{var a:i32=2;if n>0{a=9;}ret P{x:a,y:a+1};}
fn main()->i32{let p:=f(1);ret p.x+p.y;}''',
'loop_phi': '''struct P{x:i32,y:i32}
fn f(n:i32)->P{var a:i32=0;for i in 0..n{a=a+i;}ret P{x:a,y:3};}
fn main()->i32{let p:=f(4);ret p.x+p.y;}'''
}
def bench(n=60):
 results={'metadata':{'repetitions':n,'timer':'time.perf_counter_ns','scope':'whole subprocess, ELF output, stdout pipe capture, host noise; no generated-program runtime comparisons'},'cases':{}}
 with tempfile.TemporaryDirectory() as td:
  td=Path(td)
  for title,source in cases.items():
   p=td/(title+'.kru');p.write_text(source)
   times={m:[] for m in ('ssa-pair-native','ssa-edge-native')}
   manifest=None
   rng=random.Random(280)
   order=['ssa-pair-native','ssa-edge-native']*n
   rng.shuffle(order)
   for idx,mode in enumerate(order):
    exe=td/(f'{title}-{idx}.elf')
    t=time.perf_counter_ns()
    res=subprocess.run([cli,mode,p,exe],capture_output=True,timeout=5)
    elapsed=(time.perf_counter_ns()-t)/1e6
    if res.returncode: raise RuntimeError((title,mode,res.stderr[-300:]))
    times[mode].append(elapsed)
    if mode=='ssa-edge-native':manifest=res.stdout
    exe.unlink()
   t2=[]
   for j in range(n):
    start=time.perf_counter_ns()
    x=subprocess.run([lower,'0'],input=manifest,capture_output=True,timeout=5)
    t2.append((time.perf_counter_ns()-start)/1e6)
    if x.returncode:raise RuntimeError(x.stderr)
   data={name:{'median_ms':round(statistics.median(values),4),'min_ms':round(min(values),4),'max_ms':round(max(values),4)} for name,values in times.items()}
   data['native_edge_lower']={'median_ms':round(statistics.median(t2),4),'min_ms':round(min(t2),4),'max_ms':round(max(t2),4)}
   results['cases'][title]=data
 return results
if __name__=='__main__':
 v=bench();(root/'Kru-R280-Benchmark-Results.json').write_text(json.dumps(v,indent=2)+'\n');print(json.dumps(v,indent=2))
