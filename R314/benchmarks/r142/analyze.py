#!/usr/bin/env python3
"""Seed-block paired bootstrap, scoped static cost model and complete losses."""
from pathlib import Path
import csv,json,statistics,random,math,hashlib,platform
ROOT=Path(__file__).resolve().parents[2];E=ROOT/'evidence/r142'
def ci(vals):
 r=random.Random(142);boot=sorted(statistics.mean(r.choices(vals,k=len(vals))) for _ in range(5000));return [boot[125],boot[4874]]
raw=list(csv.DictReader((E/'final_raw.csv').open()));rows=[]
for row in csv.DictReader((E/'final.csv').open()):
 op=row['operation'];n=int(row['dividend_limbs']);b=int(row['divisor_limbs']);blocks=[];gblocks=[]
 for seed in range(5):
  rr=[r for r in raw if r['operation']==op and int(r['dividend_limbs'])==n and int(r['divisor_limbs'])==b and int(r['seed'])==seed]
  med=[statistics.median(float(r['ns']) for r in rr if int(r['bank'])==bank) for bank in range(3)]
  blocks.append(math.log(med[1]/med[0]));gblocks.append(math.log(med[1]/med[2]))
 rg=math.exp(statistics.mean(gblocks));cr=[math.exp(x) for x in ci(blocks)];cg=[math.exp(x) for x in ci(gblocks)]
 regime=('basecase' if n<=32 else 'difference Karatsuba' if n<=256 else 'sum Karatsuba' if n<512 else 'Toom3' if n<4096 else 'Toom4') if op=='multiply' else 'compact division; no new dispatch instrumentation'
 rows.append(dict(operation=op,an=n,bn=b,regime_from_source=regime,baseline_ns=float(row['baseline_ns']),candidate_ns=float(row['candidate_ns']),gmp_ns=float(row['gmp_ns']),candidate_over_baseline=math.exp(statistics.mean(blocks)),candidate_ci95=cr,candidate_over_gmp=rg,gmp_ci95=cg,observed_gmp_algorithm='UNKNOWN',cycles='UNKNOWN',traffic_bytes='UNKNOWN',explanation=('same public checks; frameless n1 leaf' if n==1 else 'unchanged base loop/dispatch; branch layout can still affect runtime') if op=='multiply' else 'division bytes may move with object layout; algorithm unchanged'))
shapes=list(csv.DictReader((E/'shapes_final_raw.csv').open()));sr=[]
for n,b in sorted({(int(r['an']),int(r['bn'])) for r in shapes}):
 rr=[r for r in shapes if int(r['an'])==n and int(r['bn'])==b];med=[statistics.median(float(r['ns']) for r in rr if int(r['bank'])==k) for k in range(3)]
 sr.append(dict(an=n,bn=b,padded_api_n=n,kru_ns=med[1],gmp_ns=med[2],ratio=med[1]/med[2],public_scratch_limbs=int(next(r['scratch_limbs'] for r in rr if r['bank']=='1')),square_crossproduct_model=n*n,rectangular_crossproduct_model=n*b,model_warning='Classical basecase operation model only; actual recursive paths differ. GMP scratch unknown; reported0 in raw is not a GMP scratch bound.'))
result=dict(host=dict(cpu=next(l.split(':',1)[1].strip() for l in Path('/proc/cpuinfo').read_text().splitlines() if l.startswith('model name')),kernel=platform.release()),original_cases=len(rows),cases=rows,asymmetric_cases=sr,production_change='NONE: revised candidate rejected by preregistered10% gate; shipped runtime is byte-identical to R141',gmp_favorable_medians=sum(r['candidate_ns']<r['gmp_ns'] for r in rows),gmp_separated_wins=sum(r['gmp_ci95'][1]<1 for r in rows),regressions_separated=[dict(operation=r['operation'],an=r['an'],ratio=r['candidate_over_baseline'],ci=r['candidate_ci95']) for r in rows if r['candidate_ci95'][0]>1.05],notes=['Five seed blocks x five rotated trials. Intervals apply to geometric means of per-seed median ratios.','CPU affinity/frequency/energy/cycles/cache counters UNKNOWN. No measured dynamic-dispatch instrumentation; regime labels from source only.','All asymmetric products use legal equal-length zero-padded Kru inputs versus actual rectangular GMP operands: same mathematical result, different ABI and work.','Kernel versus public overhead has not been isolated quantitatively; do not subtract GMP latency to infer API cost.'])
(E/'analysis.json').write_text(json.dumps(result,indent=2)+'\n');print(json.dumps({k:v for k,v in result.items() if k not in ('cases','asymmetric_cases')},indent=2));print('n1',rows[0]);print('thin1024',next(r for r in sr if r['an']==1024 and r['bn']==1))
