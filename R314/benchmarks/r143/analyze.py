#!/usr/bin/env python3
from pathlib import Path
import csv,json,math,random,statistics,platform,hashlib
ROOT=Path(__file__).resolve().parents[2];E=ROOT/'evidence/r143'
def interval(v):
 r=random.Random(143);a=sorted(statistics.mean(r.choices(v,k=len(v))) for _ in range(5000));return [math.exp(a[125]),math.exp(a[4874])]
raw=list(csv.DictReader((E/'paired_raw.csv').open()));rows=[]
assert len(raw)==3600,len(raw)
for n,b in sorted({(int(r['an']),int(r['bn'])) for r in raw}):
 rr=[r for r in raw if int(r['an'])==n and int(r['bn'])==b];v=[];w=[]
 for seed in range(5):
  med=[statistics.median(float(r['ns']) for r in rr if int(r['seed'])==seed and int(r['bank'])==k) for k in range(3)]
  v.append(math.log(med[1]/med[0]));w.append(math.log(med[1]/med[2]))
 med=[statistics.median(float(r['ns']) for r in rr if int(r['bank'])==k) for k in range(3)]
 rows.append(dict(an=n,bn=b,baseline_ns=med[0],rect_ns=med[1],gmp_ns=med[2],rect_over_padded=math.exp(statistics.mean(v)),padded_ci95=interval(v),rect_over_gmp=math.exp(statistics.mean(w)),gmp_ci95=interval(w),baseline_scratch_limbs=int(next(r['scratch_limbs'] for r in rr if r['bank']=='0')),rect_scratch_limbs=0,gmp_scratch='UNKNOWN',exact=True))
case=next(r for r in rows if r['an']==1024 and r['bn']==1);assert case['rect_ns']/case['baseline_ns']<0.05,case
summary=dict(host={'cpu':next(l.split(':',1)[1].strip() for l in Path('/proc/cpuinfo').read_text().splitlines() if l.startswith('model name')),'kernel':platform.release()},shape_invocations=48,distinct_shapes=len(rows),timed_batches=len(raw),seed_blocks=5,trials_per_seed=5,gate_1024x1=case,cases=rows,gmp_separated_wins=sum(r['gmp_ci95'][1]<1 for r in rows),gmp_favorable_medians=sum(r['rect_ns']<r['gmp_ns'] for r in rows),notes=['Paired geometric mean of per-seed median ratios; percentile bootstrap5000, seed143. Pooled median ns are separate statistics.','Distinct APIs: checked allocation-free rectangular vs equal-size padded accelerator vs GMP mpn rectangular.','CPU counters, energy and RSS UNKNOWN; no source compiler or universal GMP superiority claim.','Asymmetric dimensions contain n4 duplicate size pairs, retained and pooled within each seed.','Harness retains an unused candidate scratch allocation from legacy setup; it is outside timing and not needed or touched by rectangular API.'])
(E/'analysis.json').write_text(json.dumps(summary,indent=2)+'\n');print(json.dumps({k:v for k,v in summary.items() if k!='cases'},indent=2))
