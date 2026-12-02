from pathlib import Path
import json,csv,statistics as T,math,random,os
R=Path(__file__).resolve().parents[2];E=R/os.environ.get('KRU_BENCH159_EVIDENCE','evidence/r159');E.mkdir(parents=True,exist_ok=True);m=json.loads((E/'study-manifest.json').read_text());allow_partial=os.environ.get('KRU_BENCH159_PARTIAL')=='1';assert m.get('finish') or allow_partial,'study incomplete';rng=random.Random(155)
rows=[]
def interval(v):
 avg=T.mean(v);half=2.7764451051977987*T.stdev(v)/math.sqrt(len(v));return math.exp(avg),[math.exp(avg-half),math.exp(avg+half)]
for mode,a,b,sh in m['cases']:
 if not m.get('finish') and not (E/f'study-{mode}-{a}-{b}-s{sh}.csv').exists():continue
 raw=list(csv.DictReader((E/f'study-{mode}-{a}-{b}-s{sh}.csv').open()));assert {(int(x['seed']),int(x['trial']),int(x['implementation'])) for x in raw}=={(s,t,k) for s in range(5) for t in range(5) for k in range(4)}
 med={k:T.median(float(x['per_call_ns']) for x in raw if int(x['implementation'])==k) for k in range(4)}
 def pair(n,d,metric="per_call_ns"):
  blocks=[]
  for seed in range(5):
   sample={(int(x['trial']),int(x['implementation'])):float(x[metric]) for x in raw if int(x['seed'])==seed}
   blocks.append(T.mean(math.log(sample[t,n]/sample[t,d]) for t in range(5)))
  return interval(blocks)

 old,oc=pair(1,0);g,gc=pair(1,2);aa,ac=pair(3,1);scratch={k:int(next(x['scratch_bytes'] for x in raw if x['implementation']==str(k))) for k in [0,1]}
 rows.append(dict(mode=mode,an=a,bn=b,normalization_shift=sh,median_ns=med,scratch_bytes=scratch,new_old=old,new_old_ci95=oc,new_gmp=g,new_gmp_ci95=gc,aa=aa,aa_ci95=ac))
 for row in rows[-1:]:
  if 'thread_per_call_ns' in raw[0]:
   row['cpu_new_old'],row['cpu_new_old_ci95']=pair(1,0,'thread_per_call_ns');row['cpu_aa'],row['cpu_aa_ci95']=pair(3,1,'thread_per_call_ns')
def family(v):
 if not v:return dict(cases=0,status='NOT_MEASURED')
 return dict(cases=len(v),geomean_new_old=math.exp(T.mean(math.log(x['new_old']) for x in v)),geomean_new_gmp=math.exp(T.mean(math.log(x['new_gmp']) for x in v)),old_lower_medians=sum(x['median_ns'][1]<x['median_ns'][0] for x in v),old_separated_wins=sum(x['new_old_ci95'][1]<1 for x in v),old_separated_losses=sum(x['new_old_ci95'][0]>1 for x in v),gmp_lower_medians=sum(x['median_ns'][1]<x['median_ns'][2] for x in v),gmp_separated_wins=sum(x['new_gmp_ci95'][1]<1 for x in v),gmp_separated_losses=sum(x['new_gmp_ci95'][0]>1 for x in v),worst_new_old=max(x['new_old'] for x in v),aa_geomean=math.exp(T.mean(math.log(x['aa']) for x in v)),aa_separated=sum(x['aa_ci95'][0]>1 or x['aa_ci95'][1]<1 for x in v))
groups={'multiplication':[x for x in rows if x['mode']==0],'division_all':[x for x in rows if x['mode']>0],'word_division':[x for x in rows if x['mode']>0 and x['bn']==1],'multi_minimum':[x for x in rows if x['mode']==1 and x['bn']>1],'multi_expanded':[x for x in rows if x['mode']==2 and x['bn']>1],'normalized_division':[x for x in rows if x['mode']>0 and x['normalization_shift']==0],'unnormalized_division':[x for x in rows if x['mode']>0 and x['normalization_shift']>0]}
large=json.loads((R/'benchmarks/r159/large-cases.json').read_text());groups['large_quotient_validation']=[x for x in rows if [x['mode'],x['an'],x['bn'],x['normalization_shift']] in large]
holdout=json.loads((R/'benchmarks/r159/holdout-cases.json').read_text());groups['irregular_holdout']=[x for x in rows if [x['mode'],x['an'],x['bn'],x['normalization_shift']] in holdout]
result=dict(complete=bool(m.get('finish')),measured_cases=len(rows),planned_cases=len(m['cases']),method='Five seeds xfive paired trials. Student-t95% on5seed mean-log-ratio blocks,df4. Approximate independent normal block means; no multiplicity correction, familyCI, or physical replication. A/A controls retained.',families={k:family(v) for k,v in groups.items()},rows=rows);(E/('study-analysis.json' if m.get('finish') else 'partial-analysis.json')).write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result['families'],indent=2))
