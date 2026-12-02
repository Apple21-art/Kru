from pathlib import Path
import json,csv,statistics as T,math,random,os
R=Path(__file__).resolve().parents[2];E=R/os.environ.get('KRU_BENCH155_EVIDENCE','evidence/r155');E.mkdir(parents=True,exist_ok=True);m=json.loads((E/'study-manifest.json').read_text());assert m.get('finish'),'study incomplete';rng=random.Random(155)
rows=[]
def interval(values):
 v=[math.log(x) for x in values];a=sorted(math.exp(T.mean(rng.choices(v,k=len(v)))) for _ in range(5000));return math.exp(T.mean(v)),[a[124],a[4874]]
for mode,a,b,sh in m['cases']:
 raw=list(csv.DictReader((E/f'study-{mode}-{a}-{b}-s{sh}.csv').open()));assert {(int(x['seed']),int(x['trial']),int(x['implementation'])) for x in raw}=={(s,t,k) for s in range(5) for t in range(3) for k in range(4)}
 med={k:T.median(float(x['per_call_ns']) for x in raw if int(x['implementation'])==k) for k in range(4)}
 def pair(n,d):return interval([T.median(float(x['per_call_ns']) for x in raw if int(x['seed'])==s and int(x['implementation'])==n)/T.median(float(x['per_call_ns']) for x in raw if int(x['seed'])==s and int(x['implementation'])==d) for s in range(5)])
 old,oc=pair(1,0);g,gc=pair(1,2);aa,ac=pair(3,1);scratch={k:int(next(x['scratch_bytes'] for x in raw if x['implementation']==str(k))) for k in [0,1]}
 rows.append(dict(mode=mode,an=a,bn=b,normalization_shift=sh,median_ns=med,scratch_bytes=scratch,new_old=old,new_old_ci95=oc,new_gmp=g,new_gmp_ci95=gc,aa=aa,aa_ci95=ac))
def family(v):
 return dict(cases=len(v),geomean_new_old=math.exp(T.mean(math.log(x['new_old']) for x in v)),geomean_new_gmp=math.exp(T.mean(math.log(x['new_gmp']) for x in v)),old_lower_medians=sum(x['median_ns'][1]<x['median_ns'][0] for x in v),old_separated_wins=sum(x['new_old_ci95'][1]<1 for x in v),old_separated_losses=sum(x['new_old_ci95'][0]>1 for x in v),gmp_lower_medians=sum(x['median_ns'][1]<x['median_ns'][2] for x in v),gmp_separated_wins=sum(x['new_gmp_ci95'][1]<1 for x in v),gmp_separated_losses=sum(x['new_gmp_ci95'][0]>1 for x in v),worst_new_old=max(x['new_old'] for x in v),aa_geomean=math.exp(T.mean(math.log(x['aa']) for x in v)),aa_separated=sum(x['aa_ci95'][0]>1 or x['aa_ci95'][1]<1 for x in v))
groups={'multiplication':[x for x in rows if x['mode']==0],'division_all':[x for x in rows if x['mode']>0],'word_division':[x for x in rows if x['mode']>0 and x['bn']==1],'multi_minimum':[x for x in rows if x['mode']==1 and x['bn']>1],'multi_expanded':[x for x in rows if x['mode']==2 and x['bn']>1],'normalized_division':[x for x in rows if x['mode']>0 and x['normalization_shift']==0],'unnormalized_division':[x for x in rows if x['mode']>0 and x['normalization_shift']>0]}
held=json.loads((R/'benchmarks/r155/holdout-cases.json').read_text());groups['frozen_boundary_holdout']=[x for x in rows if [x['mode'],x['an'],x['bn'],x['normalization_shift']] in held]
large=json.loads((R/'benchmarks/r155/large-cases.json').read_text());groups['large_quotient_validation']=[x for x in rows if [x['mode'],x['an'],x['bn'],x['normalization_shift']] in large]
result=dict(method='5 seed-block ratios of within-seed 3-trial medians; 5000 paired bootstrap resamples. 95% per-shape percentile intervals; no multiplicity correction, no family CI or physical replication.',families={k:family(v) for k,v in groups.items()},rows=rows);(E/'study-analysis.json').write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result['families'],indent=2))
