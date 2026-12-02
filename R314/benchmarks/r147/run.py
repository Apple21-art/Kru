from pathlib import Path
import subprocess as S,json,hashlib,csv,time
R=Path(__file__).resolve().parents[2];D=R/'build/r147';E=R/'evidence/r147'
cpu=lambda:next(x.split(':',1)[1].strip() for x in Path('/proc/cpuinfo').read_text().splitlines() if x.startswith('model name'))
shapes=json.loads((R.parent/'Kru-R146/evidence/r146/benchmark-manifest.json').read_text())['shapes']
c=R/'build/r146/bigint53-pinned.so';b=D/'r146-baseline.so'
S.run(['gcc','-O2',R/'benchmarks/r147/paired.c','-ldl','/usr/lib/x86_64-linux-gnu/libgmp.so.10','-o',D/'paired-final'],check=True)
m=dict(cpu=cpu(),shapes=shapes,seeds=5,trials=3,process_runs=2,calibrated_target_ns=20000000,clock='CLOCK_MONOTONIC_RAW',affinity=0,gmp='6.3.0 mpn_mul',ids={'0':'R146 speed','1':'R147 speed','2':'GMP','3':'R147 speed A/A','4':'R147 lowmem'},candidate_sha256=hashlib.sha256((R/'build/r146/bigint53-pinned.o').read_bytes()).hexdigest(),baseline_sha256=hashlib.sha256((D/'r146-baseline.o').read_bytes()).hexdigest(),observer_sha256=hashlib.sha256((R/'benchmarks/r147/paired.c').read_bytes()).hexdigest(),start=time.strftime('%Y-%m-%dT%H:%M:%SZ',time.gmtime()),gmp_scratch='UNKNOWN',energy='UNKNOWN',cycles='UNKNOWN',peak_rss='UNKNOWN')
mp=E/'final-manifest.json'
if mp.exists():
 old=json.loads(mp.read_text());assert old['cpu']==m['cpu'] and old['candidate_sha256']==m['candidate_sha256'] and old['observer_sha256']==m['observer_sha256'],'refuse to pool a different host or artifact'
else:mp.write_text(json.dumps(m,indent=2)+'\n')
for run in range(2):
 for an,bn in shapes if run==0 else reversed(shapes):
  assert cpu()==m['cpu'],'CPU changed; start a separate window'
  out=E/f'final-p{run}-{an}-{bn}.csv';log=out.with_suffix('.log')
  if out.exists():
   r=list(csv.DictReader(out.open()))
   if len(r)==75 and {(x['seed'],x['trial'],x['implementation']) for x in r}=={(str(s),str(t),str(k)) for s in range(5) for t in range(3) for k in range(5)}:continue
  with out.open('w') as f,log.open('w') as g:S.run(['taskset','-c','0',D/'paired-final',c,b,str(an),str(bn),'5','3'],stdout=f,stderr=g,check=True)
  assert cpu()==m['cpu'],'CPU changed during measurement'
  assert len(list(csv.DictReader(out.open())))==75
  print('PASS paired',run,an,bn,flush=True)
m['finish']=time.strftime('%Y-%m-%dT%H:%M:%SZ',time.gmtime());mp.write_text(json.dumps(m,indent=2)+'\n')
