#!/usr/bin/env python3
"""External timing comparison. Small warm fresh-process builds, not cold disk.
No testing tool is a Kru production compilation dependency.
"""
from pathlib import Path
import argparse,subprocess,time,csv,statistics,hashlib,random,resource,tempfile,os
p=argparse.ArgumentParser();p.add_argument('--baseline',type=Path,required=True);p.add_argument('--trials',type=int,default=30);p.add_argument('--out',type=Path,default=Path('evidence/r120/benchmark_raw.csv'));a=p.parse_args()
root=Path(__file__).resolve().parents[2]
files=sorted((root/'benchmarks/r119/sources').glob('*.kru'))+sorted((root/'tests/r120/fixtures').glob('*.kru'))
rows=[]; parity=[]
with tempfile.TemporaryDirectory(prefix='kru120-bench-') as td:
 t=Path(td)
 for f in files:
  builds={}
  for version,r in [('R119',a.baseline),('R120',root)]:
   out=t/(version+'-'+f.stem)
   result=subprocess.run([str(r/'kru'),'fast-build',str(f),str(out)],cwd=r,stdout=subprocess.PIPE,stderr=subprocess.PIPE)
   builds[version]=(result.returncode,hashlib.sha256(out.read_bytes()).hexdigest() if out.exists() else None)
  # New feature expected only in R120. Old fixtures must remain byte-for-byte identical.
  if f.parent.name=='sources' and builds['R119']!=builds['R120']:
   raise RuntimeError(f'unchanged source regression: {f.name}: {builds}')
  parity.append((f.name,*builds['R119'],*builds['R120']))
  for i in range(a.trials):
   order=['R119','R120'];random.Random(120000+i+len(f.name)).shuffle(order)
   for ver in order:
    r=a.baseline if ver=='R119' else root
    out=t/(ver+'-'+f.stem)
    start=time.perf_counter_ns()
    result=subprocess.run([str(r/'kru'),'fast-build',str(f),str(out)],cwd=r,stdout=subprocess.PIPE,stderr=subprocess.PIPE)
    duration=(time.perf_counter_ns()-start)/1e6
    rows.append((f.name,ver,i,round(duration,6),result.returncode,out.stat().st_size if out.exists() else 0))
    if ver=='R120' and result.returncode:raise RuntimeError(f'failed new build {f}: {result.stderr.decode()}')
a.out.parent.mkdir(parents=True,exist_ok=True)
with a.out.open('w',newline='') as file:
 w=csv.writer(file);w.writerow(('fixture','compiler','trial','compile_ms','exit_code','elf_bytes'));w.writerows(rows)
parityfile=a.out.with_name('benchmark_parity.csv')
with parityfile.open('w',newline='') as file:
 w=csv.writer(file);w.writerow(('fixture','baseline_status','baseline_sha256','current_status','current_sha256'));w.writerows(parity)
for f in files:
 values={v:statistics.median(r[3] for r in rows if r[0]==f.name and r[1]==v and r[4]==0) for v in ('R119','R120') if any(r[0]==f.name and r[1]==v and r[4]==0 for r in rows)}
 print(f.name,' '.join(f'{k}={v:.3f}ms' for k,v in values.items()))
