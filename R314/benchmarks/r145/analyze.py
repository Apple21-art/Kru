#!/usr/bin/env python3
"""Hierarchical paired process/operand bootstrap; retain every case/loss."""
from pathlib import Path
from collections import defaultdict
import csv,json,math,statistics
import numpy as np
ROOT=Path(__file__).resolve().parents[2];E=ROOT/'evidence/r145';rng=np.random.default_rng(145)
processes=rng.integers(0,3,(5000,3));seeds=rng.integers(0,5,(5000,3,5))
def interval(matrix):
 a=np.asarray(matrix);bs=np.exp(a[processes[:,:,None],seeds].mean(axis=(1,2)))
 return dict(ratio=float(np.exp(a.mean())),interval_95=list(map(float,np.quantile(bs,[.025,.975]))))
all_cases=[];families=[];timed=0
for family in ('bigint53','math52'):
 groups=defaultdict(list);pooled=defaultdict(list)
 for p in range(3):
  rows=list(csv.DictReader((E/f'{family}-p{p}-raw.csv').open()))
  assert len(rows)==(42 if family=='bigint53' else 33)*75
  timed+=len(rows)
  for r in rows:
   key=(r['operation'],int(r['dividend_limbs']),int(r['divisor_limbs']));bank=int(r['bank']);seed=int(r['seed']);ns=float(r['ns'])
   groups[key,bank,p,seed].append(ns);pooled[key,bank].append(ns)
 assert all(len(v)==5 for v in groups.values())
 med={k:statistics.median(v) for k,v in groups.items()};selected=[]
 for key in sorted({k[0] for k in groups}):
  prev=[[math.log(med[key,1,p,s]/med[key,0,p,s]) for s in range(5)] for p in range(3)]
  gmp=[[math.log(med[key,1,p,s]/med[key,2,p,s]) for s in range(5)] for p in range(3)]
  x=dict(family=family,operation=key[0],an=key[1],bn=key[2],versus_r144=interval(prev),versus_gmp=interval(gmp),
         medians_ns={str(bank):statistics.median(pooled[key,bank]) for bank in range(3)})
  all_cases.append(x)
  if key[0]=='multiply' and key[1]>=512:selected.append(np.asarray(prev))
 families.append(dict(family=family,selection='original balanced multiplication sizes >=512, equal size weighting',case_count=len(selected),**interval(np.mean(selected,axis=0))))
held=[]
for family in ('bigint53','math52'):
 rows=list(csv.DictReader((E/f'{family}-held-out-raw.csv').open()));assert len(rows)==675;timed+=len(rows)
 g=defaultdict(list)
 for r in rows:g[int(r['dividend_limbs']),int(r['bank'])].append(float(r['ns']))
 for n in sorted({k[0] for k in g}):
  med={str(b):statistics.median(g[n,b]) for b in range(3)}
  held.append(dict(family=family,n=n,medians_ns=med,median_ratio_r144=med['1']/med['0'],median_ratio_gmp=med['1']/med['2'],scope='single-process exploratory held-out; descriptive medians only'))
assert timed==18225
summary=dict(timed_bank_batches=timed,kru_full_output_checks=timed*2//3,
 method='5 trial medians per operand block, 3 process launches x 5 operand sets; 5000 paired hierarchical bootstrap draws, seed145; no multiplicity correction',
 families=families,cases=all_cases,held_out=held,
 confirmed_over_5pct_regressions=[x for x in all_cases if x['versus_r144']['interval_95'][0]>1.05],
 favorable_gmp_medians={f:sum(x['medians_ns']['1']<x['medians_ns']['2'] for x in all_cases if x['family']==f) for f in ('bigint53','math52')},
 separated_gmp_wins={f:sum(x['versus_gmp']['interval_95'][1]<1 for x in all_cases if x['family']==f) for f in ('bigint53','math52')})
(E/'analysis.json').write_text(json.dumps(summary,indent=2)+'\n')
print(json.dumps({k:v for k,v in summary.items() if k not in ('cases','held_out')},indent=2))
