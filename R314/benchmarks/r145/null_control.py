#!/usr/bin/env python3
"""Same-image A/A controls; identical observers, allocation pattern and order."""
from pathlib import Path
from collections import defaultdict
import subprocess,csv,json,math,statistics
import numpy as np
ROOT=Path(__file__).resolve().parents[2];D=ROOT/'build/r145';E=ROOT/'evidence/r145';commands=[]
for p in range(3):
 for family in ('bigint53','math52'):
  prefix=E/f'aa-{family}-p{p}';so=D/f'{family}-baseline.so';cmd=['taskset','-c','0',str(D/'paired-final'),str(so),str(so),str(prefix)+'-raw.csv']
  if family=='math52':cmd+=['--mul-only']
  commands.append(cmd)
  with open(str(prefix)+'.csv','w') as o,open(str(prefix)+'.log','w') as e:subprocess.run(cmd,check=True,stdout=o,stderr=e)
  print(f'A/A {family} process{p} PASS',flush=True)
rng=np.random.default_rng(145);ps=rng.integers(0,3,(5000,3));ss=rng.integers(0,5,(5000,3,5));results=[];samples=0
for family in ('bigint53','math52'):
 g=defaultdict(list)
 for p in range(3):
  rows=list(csv.DictReader((E/f'aa-{family}-p{p}-raw.csv').open()));samples+=len(rows)
  for r in rows:g[r['operation'],int(r['dividend_limbs']),int(r['bank']),p,int(r['seed'])].append(float(r['ns']))
 selected=[]
 for n in sorted({k[1] for k in g if k[0]=='multiply' and k[1]>=512}):
  selected.append(np.array([[math.log(statistics.median(g['multiply',n,1,p,s])/statistics.median(g['multiply',n,0,p,s])) for s in range(5)] for p in range(3)]))
 a=np.mean(selected,axis=0);bs=np.exp(a[ps[:,:,None],ss].mean(axis=(1,2)));lo,hi=map(float,np.quantile(bs,[.025,.975]))
 results.append(dict(family=family,ratio=float(np.exp(a.mean())),interval_95=[lo,hi],contains_one=lo<=1<=hi))
assert samples==16875
(E/'aa-analysis.json').write_text(json.dumps(dict(scope='same-image large-family null controls, not hardware replication or proof of no bias',timed_bank_batches=samples,results=results,commands=commands),indent=2)+'\n')
print(json.dumps(results,indent=2))
