#!/usr/bin/env python3
"""Paired subprocess compilation benchmark for R252 vs R253.

Measurements include the public CLI startup and ELF publication. Separate
processes and unique output paths preserve the cold-start cost and avoid
mistaken success from O_EXCL on preexisting paths. No Python compiler runtime.
"""
from pathlib import Path
import statistics, subprocess, argparse, csv, time, tempfile
ROOT=Path(__file__).resolve().parents[2]
P=argparse.ArgumentParser()
P.add_argument('--r252',type=Path,help='path to R252 public kru driver')
P.add_argument('--out',type=Path,default=ROOT/'benchmarks/r253/timings.csv')
P.add_argument('--quick',action='store_true')
args=P.parse_args()
engines=[('R253',ROOT/'kru')]
if args.r252:engines.insert(0,('R252',args.r252.resolve()))
for name,exe in engines:
 assert exe.exists(),(name,exe)

def source_program(k):
 return ('fn f(n:i32)->i32 {var x:i32=0;\n'+
         ''.join(f'if n < {i} {{x=x+1;}} else {{x=x+2;}}\n' for i in range(k))+
         'ret x;}\nfn main()->i32 {ret f(3);}\n')

cases={
 'tiny':'fn main()->i32 {ret 7;}\n',
 'recursion':'fn f(n:i32)->i32 {if n==0 {ret 0;}ret 1+f(n-1);}fn main()->i32 {ret f(17);}\n',
 'signed division':'fn main()->i32 {var a:i32=211;var b:i32=3;ret a/b;}\n',
 'buffer view':'fn main()->i32 {var b:buffer=buf(16);set(b,8,67);var v:buffer=subbuf(b,8,3);ret get(v,0);}\n',
 'popcnt32':'fn main()->i32 {var x:u32=123456;ret popcnt32(x);}\n',
 'joins25':source_program(25),
 'joins100':source_program(100),
 'joins300':source_program(300),
}
results=[]
with tempfile.TemporaryDirectory(prefix='kru-r253-bench-') as t:
 d=Path(t)
 for case,source in cases.items():
  f=d/(case+'.kru');f.write_text(source)
  samples={};result_blobs={}
  for name,exe in engines:
   warmups=2 if args.quick else 6
   reps=(5 if args.quick else 30) if not case.startswith('joins') else (4 if args.quick else 11)
   vals=[]
   out=d/(case+'-'+name+'.elf')
   for run in range(warmups+reps):
    out.unlink(missing_ok=True)
    start=time.perf_counter_ns()
    p=subprocess.run([str(exe),'ssa-wide-native',str(f),str(out)],cwd=exe.parent,
                     capture_output=True,input=b'',timeout=15)
    elapsed=(time.perf_counter_ns()-start)/1e6
    if p.returncode or not out.exists():raise RuntimeError((name,case,p.returncode,p.stderr[-300:]))
    if run==0:result_blobs[name]=out.read_bytes()
    else:assert out.read_bytes()==result_blobs[name],(name,case,'nondeterministic binary')
    if run>=warmups:vals.append(elapsed)
   s=sorted(vals)
   p95=s[int((len(s)-1)*.95)]
   results.append((case,name,len(vals),round(statistics.median(vals),4),round(p95,4),len(result_blobs[name])))
  # Identical binaries are a strong structural regression check on tests
  # where the cache changes only proof cost, not semantic conclusions.
  if len(result_blobs)==2:
   assert result_blobs['R252']==result_blobs['R253'],case+' codegen changed'
  msg='; '.join(f'{name}={statistics.median([v[3] for v in results if v[0]==case and v[1]==name]):.3f} ms' for name,_ in engines)
  print(case,msg,'size',len(result_blobs['R253']),flush=True)
args.out.parent.mkdir(parents=True,exist_ok=True)
with args.out.open('w',newline='') as f:
 w=csv.writer(f);w.writerow(['case','release','measured_runs','median_ms','p95_ms','generated_elf_bytes']);w.writerows(results)
print('Saved',args.out)
