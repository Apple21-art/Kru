from pathlib import Path
import csv,json,math,random,statistics as T
R=Path(__file__).resolve().parents[2];E=R/'evidence/r148';m=json.loads((E/'final-manifest.json').read_text());assert m.get('finish');rng=random.Random(148)
def ci(x):
 x=[math.log(v) for v in x];v=sorted(math.exp(T.mean(rng.choices(x,k=len(x)))) for _ in range(5000));return math.exp(T.mean(x)),[v[124],v[4874]]
rows=[]
for mode,an,bn in m['cases']:
 data=[]
 for p in range(2):
  rr=list(csv.DictReader((E/f'final-p{p}-{mode}-{an}-{bn}.csv').open()));assert len(rr)==60
  assert {(int(x['seed']),int(x['trial']),int(x['implementation'])) for x in rr}=={(s,t,k) for s in range(5) for t in range(3) for k in range(4)}
  data +=[{**x,'process':p} for x in rr]
 med={k:T.median(float(x['per_call_ns']) for x in data if int(x['implementation'])==k) for k in range(4)}
 def ratio(a,b):
  blocks=[]
  for s in range(5):
   v=[]
   for p in range(2):
    n={k:T.median(float(x['per_call_ns']) for x in data if int(x['seed'])==s and x['process']==p and int(x['implementation'])==k) for k in [a,b]};v.append(n[a]/n[b])
   blocks.append(math.sqrt(v[0]*v[1]))
  return ci(blocks)
 old,oc=ratio(1,0);g,gc=ratio(1,2);aa,ac=ratio(3,1);scratch={k:int(next(x['scratch_bytes'] for x in data if x['implementation']==str(k))) for k in [0,1]}
 rows.append(dict(mode=mode,an=an,bn=bn,ns=med,scratch=scratch,new_old=old,new_old_ci95=oc,new_gmp=g,new_gmp_ci95=gc,aa=aa,aa_ci95=ac))
def family(v):return dict(cases=len(v),geomean_new_old=math.exp(T.mean(math.log(x['new_old']) for x in v)),geomean_new_gmp=math.exp(T.mean(math.log(x['new_gmp']) for x in v)),better_old_medians=sum(x['ns'][1]<x['ns'][0] for x in v),separated_old_wins=sum(x['new_old_ci95'][1]<1 for x in v),separated_old_losses=sum(x['new_old_ci95'][0]>1 for x in v),better_gmp_medians=sum(x['ns'][1]<x['ns'][2] for x in v),separated_gmp_wins=sum(x['new_gmp_ci95'][1]<1 for x in v),worst_old=max(x['new_old'] for x in v),worst_gmp=max(x['new_gmp'] for x in v))
groups={'multiplication_all':[x for x in rows if x['mode']==0],'multiplication_unequal':[x for x in rows if x['mode']==0 and x['an']!=x['bn']],'multiplication_blocked':[x for x in rows if x['mode']==0 and x['scratch'][0]==0<x['scratch'][1]],'division_minimum':[x for x in rows if x['mode']==1],'division_expanded':[x for x in rows if x['mode']==2]}
a=dict(families={k:family(v) for k,v in groups.items()},aa_max_percent=max(abs(x['aa']-1)*100 for x in rows),aa_excludes_one=sum(x['aa_ci95'][0]>1 or x['aa_ci95'][1]<1 for x in rows),rows=rows)
(E/'final-analysis.json').write_text(json.dumps(a,indent=2)+'\n');print(json.dumps({k:v for k,v in a.items() if k!='rows'},indent=2))
