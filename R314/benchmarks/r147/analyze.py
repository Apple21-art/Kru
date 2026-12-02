from pathlib import Path
import csv,json,math,statistics as T,random
R=Path(__file__).resolve().parents[2];E=R/'evidence/r147';m=json.loads((E/'final-manifest.json').read_text());rng=random.Random(147)
def ci(v):
 x=[math.log(t) for t in v];b=sorted(math.exp(T.mean(rng.choices(x,k=5))) for _ in range(5000));return math.exp(T.mean(x)),[b[124],b[4874]]
rows=[]
for an,bn in m['shapes']:
 data=[]
 for p in range(2):
  for x in csv.DictReader((E/f'final-p{p}-{an}-{bn}.csv').open()):data.append({**x,'process':p})
 med={k:T.median(float(x['per_call_ns']) for x in data if int(x['implementation'])==k) for k in range(5)}
 def ratio(a,b):
  blocks=[]
  for s in range(5):
   rv=[]
   for p in range(2):
    v={k:T.median(float(x['per_call_ns']) for x in data if int(x['seed'])==s and x['process']==p and int(x['implementation'])==k) for k in [a,b]};rv.append(v[a]/v[b])
   blocks.append(math.sqrt(rv[0]*rv[1]))
  return ci(blocks)
 old,oc=ratio(1,0);g,gc=ratio(1,2);low,lc=ratio(4,1);aa,ac=ratio(3,1)
 scratch={k:int(next(x['scratch_bytes'] for x in data if x['implementation']==str(k))) for k in [0,1,4]}
 rows.append(dict(an=an,bn=bn,ns=med,scratch=scratch,r147_r146=old,r147_r146_ci95=oc,r147_gmp=g,r147_gmp_ci95=gc,low_fast=low,low_fast_ci95=lc,aa=aa,aa_ci95=ac))
def family(v):return dict(cases=len(v),geomean_r147_r146=math.exp(T.mean(math.log(x['r147_r146']) for x in v)),geomean_r147_gmp=math.exp(T.mean(math.log(x['r147_gmp']) for x in v)),favorable_gmp_medians=sum(x['ns'][1]<x['ns'][2] for x in v),separated_gmp=sum(x['r147_gmp_ci95'][1]<1 for x in v),separated_r146_losses=sum(x['r147_r146_ci95'][0]>1 for x in v),worst_r146=max(x['r147_r146'] for x in v),low_fast_geomean=math.exp(T.mean(math.log(x['low_fast']) for x in v)))
result=dict(all=family(rows),large_balanced=family([x for x in rows if x['an']==x['bn'] and x['an']>=16383]),aa_max_percent=max(abs(x['aa']-1)*100 for x in rows),aa_excludes_one=sum(x['aa_ci95'][0]>1 or x['aa_ci95'][1]<1 for x in rows),rows=rows)
(E/'final-analysis.json').write_text(json.dumps(result,indent=2)+'\n');print(json.dumps({k:v for k,v in result.items() if k!='rows'},indent=2))
