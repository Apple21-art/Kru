#!/usr/bin/env python3
"""Hierarchical process/operand-seed bootstrap of equal-batch GMP adapters."""
from pathlib import Path
import csv,json,math,statistics,random
ROOT=Path(__file__).resolve().parents[2];E=ROOT/'evidence/r144'
def hierarchy(processes):
 rng=random.Random(144);boot=[]
 for _ in range(5000):
  sampled=[]
  for p in rng.choices(processes,k=len(processes)):sampled.extend(rng.choices(p,k=len(p)))
  boot.append(statistics.mean(sampled))
 boot.sort();return [math.exp(boot[125]),math.exp(boot[4874])]
result={}
for mode in ('c1','random','submul'):
 data=[list(csv.DictReader((E/f'matched-{mode}-{p}-raw.csv').open())) for p in range(3)];sizes=sorted({int(r['dividend_limbs']) for r in data[0]});by_size={};rows=[]
 for n in sizes:
  processes=[]
  for records in data:
   seeds=[]
   for seed in range(5):
    rr=[r for r in records if int(r['dividend_limbs'])==n and int(r['seed'])==seed];m=[statistics.median(float(r['ns']) for r in rr if int(r['bank'])==k) for k in range(3)];seeds.append(math.log(m[1]/m[0]))
   processes.append(seeds)
  by_size[n]=processes;flat=[x for p in processes for x in p];med=[statistics.median(float(r['ns']) for records in data for r in records if int(r['dividend_limbs'])==n and int(r['bank'])==k) for k in range(3)]
  rows.append(dict(n=n,kru_ns=med[1],gmp_identity_ns=med[0],gmp_generic_ns=med[2],paired_ratio=math.exp(statistics.mean(flat)),ci95=hierarchy(processes)))
 family=[[statistics.mean(by_size[n][p][seed] for n in sizes) for seed in range(5)] for p in range(3)];result[mode]=dict(cases=rows,family_ratio=math.exp(statistics.mean(x for p in family for x in p)),family_ci95=hierarchy(family),independent_process_runs=3,seeds_per_process=5,trials_per_seed=5)
result['method']='Equal batch counts, one pinned CPU; hierarchical bootstrap processes then operand seeds, preserving size correlation;5000samples, seed144. Three processes do not establish cross-host replication. No multiplicity correction.'
(E/'matched-analysis.json').write_text(json.dumps(result,indent=2)+'\n')
for k,v in result.items():
 if k!='method':print(k,v['family_ratio'],v['family_ci95'],v['cases'][-1])
