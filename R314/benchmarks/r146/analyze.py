#!/usr/bin/env python3
"""All outcomes, paired seed-block intervals and same-image null controls."""
from pathlib import Path
import json,csv,math,statistics as T,random,collections
R=Path(__file__).resolve().parents[2];E=R/'evidence/r146';manifest=json.loads((E/'benchmark-manifest.json').read_text());rng=random.Random(146146)
def interval(blocks):
 v=[math.log(x) for x in blocks];res=sorted(math.exp(T.mean(rng.choices(v,k=len(v)))) for _ in range(10000))
 return math.exp(T.mean(v)),[res[249],res[9749]]
rows=[]
for an,bn in manifest['shapes']:
 data=[]
 for process in range(2):
  for x in csv.DictReader((E/f'final-p{process}-{an}-{bn}.csv').open()):data.append({**x,'process':process})
 median={k:T.median(float(x['per_call_ns']) for x in data if int(x['implementation'])==k) for k in [1,2,3]+([0] if an==bn else [])}
 def paired(num,den):
  blocks=[]
  for seed in range(5):
   ratios=[]
   for process in range(2):
    vals={k:T.median(float(x['per_call_ns']) for x in data if x['process']==process and int(x['seed'])==seed and int(x['implementation'])==k) for k in [num,den]}
    ratios.append(vals[num]/vals[den])
   blocks.append(math.exp(T.mean(math.log(x) for x in ratios)))
  return interval(blocks)
 ratio,ci=paired(1,2);aa,aaci=paired(3,1);old,oldci=paired(1,0) if an==bn else ('UNKNOWN',['UNKNOWN','UNKNOWN'])
 scratch=int(next(x['scratch_bytes'] for x in data if x['implementation']=='1'))
 rows.append(dict(an=an,bn=bn,candidate_ns=median[1],gmp_ns=median[2],baseline_ns=median.get(0,'UNKNOWN'),candidate_over_gmp=ratio,gmp_ci95=ci,candidate_over_baseline=old,baseline_ci95=oldci,aa_ratio=aa,aa_ci95=aaci,status='SEPARATED_WIN' if ci[1]<1 else 'SEPARATED_LOSS' if ci[0]>1 else 'UNSEPARATED',candidate_caller_scratch_bytes=scratch,gmp_internal_scratch_bytes='UNKNOWN',raw_samples_per_implementation=50,unique_input_seeds=5,process_runs=2,min_batch_ns=min(int(x['wall_ns']) for x in data),cycles='UNKNOWN',instructions='UNKNOWN',peak_rss_bytes='UNKNOWN',energy_joules='UNKNOWN',compiled_source_parity='NOT_THIS_COMPARISON'))
def family(predicate):
 v=[x for x in rows if predicate(x)]
 return dict(cases=len(v),median_favorable=sum(x['candidate_ns']<x['gmp_ns'] for x in v),separated_wins=sum(x['status']=='SEPARATED_WIN' for x in v),separated_losses=sum(x['status']=='SEPARATED_LOSS' for x in v),geometric_ratio=math.exp(T.mean(math.log(x['candidate_over_gmp']) for x in v)),worst_ratio=max(x['candidate_over_gmp'] for x in v))
result=dict(method='per-process trial medians, geometric pairing by each of5 input seeds, seed-block bootstrap10,000 samples; inputs repeat across2 process runs',all=family(lambda x:True),large_balanced=family(lambda x:x['an']==x['bn'] and x['an']>=16383),large_useful=family(lambda x:min(x['an'],x['bn'])>=8192),aa_excludes_one=sum(x['aa_ci95'][1]<1 or x['aa_ci95'][0]>1 for x in rows),aa_largest_absolute_percent=max(abs(x['aa_ratio']-1)*100 for x in rows),rows=rows)
(E/'analysis.json').write_text(json.dumps(result,indent=2)+'\n')
with (E/'scorecard.csv').open('w') as f:
 fields=list(rows[0]);w=csv.DictWriter(f,fieldnames=fields);w.writeheader();w.writerows(rows)
print(json.dumps({k:v for k,v in result.items() if k!='rows'},indent=2))
