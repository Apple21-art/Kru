#!/usr/bin/env python3
"""Development-only matched source compilation latency and binary parity."""
from pathlib import Path
from subprocess import run
from statistics import median,geometric_mean
from time import perf_counter_ns
import csv,hashlib,random,tempfile
new=Path(__file__).resolve().parents[2];old=Path('/mnt/data/kru_r121_work')
fs=sorted((new/'benchmarks/r119/sources').glob('*.kru'))
assert len(fs)==6,len(fs)
rng=random.Random(122);rows=[];parity=[]
with tempfile.TemporaryDirectory(prefix='kru-r122-latency-') as t:
 for f in fs:
  sh=[]
  for tag,root in [('R121',old),('R122',new)]:
   p=run([str(root/'kru'),'fast-build',str(f),str(Path(t)/(tag+'.elf'))],cwd=root,capture_output=True)
   if p.returncode:raise RuntimeError(f'{tag} {f}: {p.stderr}')
   sh.append(hashlib.sha256((Path(t)/(tag+'.elf')).read_bytes()).hexdigest())
  parity.append((f.name,*sh,sh[0]==sh[1]))
  for trial in range(18):
   names=['R121','R122'];rng.shuffle(names)
   for tag in names:
    root=old if tag=='R121' else new
    cmd=[str(root/'kru'),'fast-build',str(f),str(Path(t)/(tag+'.elf'))]
    t0=perf_counter_ns();p=run(cmd,cwd=root,capture_output=True);dt=(perf_counter_ns()-t0)/1e6
    if p.returncode:raise RuntimeError(p.stderr)
    rows.append((f.name,trial,tag,dt))
out=new/'evidence/r122';out.mkdir(parents=True,exist_ok=True)
for n,header,values in [('build_raw.csv',['fixture','trial','compiler','ms'],rows),('output_parity.csv',['fixture','r121_sha','r122_sha','identical'],parity)]:
 with (out/n).open('w',newline='') as f:
  w=csv.writer(f);w.writerow(header);w.writerows(values)
ratios=[]
for f in fs:
 a=median(x[3] for x in rows if x[0]==f.name and x[2]=='R121');b=median(x[3] for x in rows if x[0]==f.name and x[2]=='R122')
 ratios.append(b/a); print(f'{f.name}: R121={a:.4f}ms R122={b:.4f}ms ratio={b/a:.3f}')
print('R122/R121 geomean ratio:',f'{geometric_mean(ratios):.4f}','output parity:',all(x[-1] for x in parity))
