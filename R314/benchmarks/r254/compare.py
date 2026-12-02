#!/usr/bin/env python3
"""Paired medians: R253 strict wide native vs R254 strict wide native.
Whole compiler process from startup to generated ELF publication.
"""
from pathlib import Path
import tempfile,time,subprocess,statistics,csv,argparse
ROOT=Path(__file__).resolve().parents[2]
from importlib.machinery import SourceFileLoader
suite=SourceFileLoader('r253',str(ROOT/'tests/r253/test_ssa_identity_cache.py')).load_module()
def sample(kind):
 if kind=='tiny': return 'fn main()->i32 {ret 19;}\n'
 if kind=='recursive': return 'fn f(n:i32)->i32 {if n==0 {ret 0;}ret 1+f(n-1);}\nfn main()->i32 {ret f(19);}\n'
 if kind=='joins-100': return suite.many_joins(100)
 if kind=='joins-300': return suite.many_joins(300)
 return 'fn main()->i32 {let x:i32=1;let y:i32=2;ret (x+y)*3;}\n'
def measure(kru,src,out,rounds=21,warmup=5):
 durations=[];last=None
 for i in range(warmup+rounds):
  out.unlink(missing_ok=True)
  start=time.perf_counter_ns()
  r=subprocess.run([str(kru),'ssa-wide-native',str(src),str(out)],capture_output=True,input=b'',timeout=20)
  elapsed=(time.perf_counter_ns()-start)/1e6
  if r.returncode!=0 or not out.exists():raise RuntimeError((kru,r.stderr[-400:]))
  b=out.read_bytes()
  if last is not None and b!=last:raise RuntimeError('non-deterministic generated code')
  last=b
  if i>=warmup:durations.append(elapsed)
 return statistics.median(durations),len(last),last

def main():
 ap=argparse.ArgumentParser();ap.add_argument('--r253',type=Path,required=True);a=ap.parse_args()
 rows=[]
 with tempfile.TemporaryDirectory(prefix='kru-r254-bench-') as td:
  d=Path(td)
  for kind in ('tiny','recursive','joins-100','joins-300'):
   f=d/(kind+'.kru');f.write_text(sample(kind))
   med1,n1,b1=measure(a.r253.resolve(),f,d/'r253.elf');med2,n2,b2=measure(ROOT/'kru',f,d/'r254.elf')
   row={'case':kind,'R253_median_ms':round(med1,4),'R254_median_ms':round(med2,4),'R253_elf_bytes':n1,'R254_elf_bytes':n2,'byte_identical':b1==b2}
   print(row,flush=True);rows.append(row)
 path=ROOT/'benchmarks/r254/timings.csv'
 with path.open('w',newline='') as f:
  w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
if __name__=='__main__':main()
