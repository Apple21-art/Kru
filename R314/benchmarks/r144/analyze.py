#!/usr/bin/env python3
from pathlib import Path
import csv,json,math,random,statistics,platform
ROOT=Path(__file__).resolve().parents[2];E=ROOT/'evidence/r144'
def ci(logs):
 r=random.Random(144);boot=sorted(statistics.mean(r.choices(logs,k=len(logs))) for _ in range(5000));return [math.exp(boot[125]),math.exp(boot[4874])]
def read(summary,raw):
 data=list(csv.DictReader(raw.open()));out=[]
 for row in csv.DictReader(summary.open()):
  n=int(row['dividend_limbs']);b=int(row['divisor_limbs']);op=row['operation'];logs=[];gl=[]
  for seed in range(5):
   rr=[r for r in data if r['operation']==op and int(r['dividend_limbs'])==n and int(r['divisor_limbs'])==b and int(r['seed'])==seed];med=[statistics.median(float(r['ns']) for r in rr if int(r['bank'])==k) for k in range(3)];logs.append(math.log(med[1]/med[0]));gl.append(math.log(med[1]/med[2]))
  out.append(dict(operation=op,n=n,bn=b,old_ns=float(row['baseline_ns']),new_ns=float(row['candidate_ns']),gmp_ns=float(row['gmp_ns']),old_ratio=math.exp(statistics.mean(logs)),old_ci95=ci(logs),gmp_ratio=math.exp(statistics.mean(gl)),gmp_ci95=ci(gl)))
 return out
structured=[]
for c in ['1','2','3','17','18446744073709551615','random']:
 rows=read(E/f'retained-structured-{c}.csv',E/f'retained-structured-{c}-raw.csv')
 assert len(rows)==8
 for r in rows:r['coefficient']=c;assert r['gmp_ci95'][1]<0.1,(c,r)
 structured+=rows
dense=read(E/'fixed-dense.csv',E/'fixed-dense-raw.csv');reg=[r for r in dense if r['old_ci95'][0]>1.05]
failed={}
for name in ['diff','first-chains','second-chains','combined']:
 raw=E/(name+'-raw.csv');summ=E/(name+'.csv')
 if not raw.exists():continue
 rr=read(summ,raw);family={512,513,1024,2048,4096,8191,8192,8209,10001,12001,16384};fam=[r for r in rr if r['operation']=='multiply' and r['n'] in family];failed[name]={'large_geomean_ratio':math.exp(statistics.mean(math.log(r['old_ratio']) for r in fam)),'retained':False,'cases':rr}
controls={c:read(E/f'retained-equal-batches-{c}.csv',E/f'retained-equal-batches-{c}-raw.csv') for c in ('1','random')}
same={c:read(E/f'retained-same-identity-{c}.csv',E/f'retained-same-identity-{c}-raw.csv') for c in ('1','random')}
submul=read(E/'retained-submul-random.csv',E/'retained-submul-random-raw.csv')
result=dict(gmp_submul_identity=submul,same_identity_gmp=same,equal_batch_controls=controls,host={'cpu':next(l.split(':',1)[1].strip() for l in Path('/proc/cpuinfo').read_text().splitlines() if l.startswith('model name')),'kernel':platform.release()},structured=structured,dense=dense,failed=failed,structured_cases=len(structured),dense_cases=len(dense),dense_confirmed_over5pct_regressions=reg,scope='large near-radix exact products; dense fallback still loses GMP',notes=['Five seed blocks/five rotated trials, percentile bootstrap5000 at seed144. One process run per coefficient; no multiplicity correction.','Structured coefficient random is deterministic per operand seed; coefficients are fixed before timed trials.','Structured candidate batches128, comparator batches1 or8; warm throughput per call, not equal batch durations or latency.','Scratch queries/validation unchanged; fast path does not touch scratch but callers still reserve the old exact query.','Cycles/energy/RSS/hardware counters UNKNOWN.'])
assert not reg,reg
(E/'analysis.json').write_text(json.dumps(result,indent=2)+'\n');print('structured cases',len(structured),'dense cases',len(dense),'regressions',reg)
for r in structured:
 if r['n']==65536:print(r)
