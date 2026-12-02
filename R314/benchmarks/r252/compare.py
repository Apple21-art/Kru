#!/usr/bin/env python3
"""R252 paired native compiler latency, generated ELF footprint, and CFG stage attribution.
Wall time from process start through output creation, not CPU-only. Fail-closed
unsupported baseline programs are not silently treated as zero-time successes.
"""
import argparse,csv,random,statistics,subprocess,tempfile,time
from pathlib import Path
p=argparse.ArgumentParser()
p.add_argument('--r251',type=Path,required=True)
p.add_argument('--out',type=Path,default=Path(__file__).with_name('timings.csv'))
a=p.parse_args()
root=Path(__file__).resolve().parents[2]
old=a.r251.resolve();new=root/'kru'
assert old.exists() and new.exists()
cases={
 'tiny':'fn main()->i32 {ret 19;}\n',
 'recursive':'fn f(n:i32)->i32 {if n==0 {ret 0;} ret 1+f(n-1);} fn main()->i32 {ret f(8);}\n',
 'if-merge':'fn main()->i32 {var x:i32=4;if x==4 {x=11;}else {x=17;}ret x;}\n',
 'signed-div':'fn main()->i32 {var a:i32=479;var b:i32=7;ret a/b;}\n',
 'unsigned-div':'fn main()->u64 {var a:u64=92345;var b:u64=37;ret a/b;}\n',
 'checked-shift':'fn main()->i32 {var x:i32=7;var c:i32=5;ret x<<c;}\n',
 'popcnt':'fn main()->i32 {var x:u64=255;var y:i32=popcnt64(x);ret y;}\n',
}
rows=[];rng=random.Random(252)
with tempfile.TemporaryDirectory(prefix='kru-r252-paired-bench-') as t:
 d=Path(t)
 for name,src in cases.items():
  f=d/(name+'.kru');f.write_text(src)
  candidates=[]
  for label,compiler in [('R251',old),('R252',new)]:
   out=d/(name+'-'+label+'.elf')
   out.unlink(missing_ok=True)
   r=subprocess.run([str(compiler),'ssa-wide-native',str(f),str(out)],capture_output=True,timeout=20)
   if r.returncode or not out.exists():
    rows.append([name,label,'unsupported','','','']);continue
   candidates.append((label,compiler,out))
  samples={label:[] for label,_,_ in candidates}
  for i in range(36):
   c=candidates.copy();rng.shuffle(c)
   for label,compiler,out in c:
    out.unlink(missing_ok=True)
    start=time.perf_counter_ns()
    r=subprocess.run([str(compiler),'ssa-wide-native',str(f),str(out)],capture_output=True,timeout=20)
    ms=(time.perf_counter_ns()-start)/1e6
    if r.returncode or not out.exists():raise RuntimeError((name,label,r.stderr[-150:]))
    if i>=6:samples[label].append(ms)
  for label,compiler,out in candidates:
   v=sorted(samples[label]);p95=v[int(0.95*(len(v)-1))]
   rows.append([name,label,'pass',f'{statistics.median(v):.4f}',f'{p95:.4f}',str(out.stat().st_size)])
 # Large CFG attribution: sample at lower cadence; the slow source frontend
 # dominates and would distort the 30-run tiny-case comparison.
 f=d/'joins300.kru'
 f.write_text('fn f(n:i32)->i32 {var x:i32=0;\n'+''.join(f'if n < {i} {{x=x+1;}} else {{x=x+2;}}\n' for i in range(300))+'ret x;}\nfn main()->i32 {ret f(3);}\n')
 fssa=d/'joins300.ssa.machine';fir=d/'joins300.krir32';felf=d/'joins300.elf'
 modejobs=[('ssa-wide-native',[new,'ssa-wide-native',f,felf],felf),
           ('emit-ssa-machine',[new,'emit-ssa-machine',f,fssa],fssa),
           ('emit-ir32',[new,'emit-ir32',fssa,fir],fir),
           ('wide-native',[new,'wide-native',fir,felf],felf)]
 # Prime prerequisites before timed jobs; out paths must be absent each run.
 for label,cmd,dst in modejobs:
  dst.unlink(missing_ok=True)
  r=subprocess.run([str(x) for x in cmd],capture_output=True,timeout=30)
  if r.returncode:raise RuntimeError((label,r.stderr[-300:]))
 for label,cmd,dst in modejobs:
  vals=[]
  for i in range(7):
   dst.unlink(missing_ok=True)
   now=time.perf_counter_ns()
   r=subprocess.run([str(x) for x in cmd],capture_output=True,timeout=30)
   vals.append((time.perf_counter_ns()-now)/1e6)
   if r.returncode:raise RuntimeError((label,r.stderr[-100:]))
  vals.sort()
  rows.append(['joins300:'+label,'R252','pass',f'{statistics.median(vals):.4f}',f'{vals[-1]:.4f}',str(dst.stat().st_size)])
a.out.parent.mkdir(parents=True,exist_ok=True)
with a.out.open('w',newline='') as f:
 w=csv.writer(f);w.writerow(['program','version','status','median_ms','p95_ms','elf_or_output_bytes']);w.writerows(rows)
for row in rows:print(', '.join(row))
