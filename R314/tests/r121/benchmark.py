#!/usr/bin/env python3
"""Development-only side-by-side compiler benchmarking; no production dependency."""
from pathlib import Path
from subprocess import run
from time import perf_counter_ns
from statistics import median,geometric_mean
import csv,hashlib,random,tempfile
r121=Path(__file__).resolve().parents[2];r120=Path('/mnt/data/kru_r120_work')
fixtures=sorted((r121/'benchmarks/r119/sources').glob('*.kru'))
rng=random.Random(121)
rows=[]; parity=[]
with tempfile.TemporaryDirectory(prefix='kru-r121-bench-') as td:
 for f in fixtures:
  outs={}
  for tag,root in [('R120',r120),('R121',r121)]:
   x=Path(td)/(tag+'.'+f.stem)
   res=run([str(root/'kru'),'fast-build',str(f),str(x)],cwd=root,capture_output=True)
   if res.returncode:raise RuntimeError(f'{tag} {f.name}: '+res.stderr.decode())
   outs[tag]=hashlib.sha256(x.read_bytes()).hexdigest()
  parity.append([f.name,outs['R120'],outs['R121'],outs['R120']==outs['R121']])
  for trial in range(28):
   order=['R120','R121'];rng.shuffle(order)
   for tag in order:
    root=r120 if tag=='R120' else r121
    x=Path(td)/(tag+'.'+f.stem)
    t0=perf_counter_ns();p=run([str(root/'kru'),'fast-build',str(f),str(x)],cwd=root,capture_output=True);t1=perf_counter_ns()
    if p.returncode:raise RuntimeError(p.stderr.decode())
    rows.append([f.name,trial,tag,(t1-t0)/1e6])
with (r121/'evidence/r121/benchmark_raw.csv').open('w',newline='') as out:
 w=csv.writer(out);w.writerow(['fixture','trial','release','elapsed_ms']);w.writerows(rows)
with (r121/'evidence/r121/benchmark_parity.csv').open('w',newline='') as out:
 w=csv.writer(out);w.writerow(['fixture','R120_SHA256','R121_SHA256','byte_identical']);w.writerows(parity)
ratios=[]
for f in fixtures:
 a=median(x[3] for x in rows if x[0]==f.name and x[2]=='R120')
 b=median(x[3] for x in rows if x[0]==f.name and x[2]=='R121')
 ratios.append(b/a)
 print(f.name, f'{a:.4f} ms', f'{b:.4f} ms', 'ratio',f'{b/a:.4f}')
print('geomean R121/R120:',f'{geometric_mean(ratios):.4f}', 'byte-identical scalar outputs:',all(x[3] for x in parity))
