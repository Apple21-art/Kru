#!/usr/bin/env python3
"""Frozen ordinary-input scorecard. Run only after all CPU-heavy checks finish."""
import subprocess as S,json,hashlib,csv,os,platform,time
from pathlib import Path
R=Path(__file__).resolve().parents[2];D=R/'build/r146';E=R/'evidence/r146';E.mkdir(exist_ok=True)
balanced=[1,2,3,4,7,8,16,32,33,64,128,256,512,1024,4095,4096,4097,8193,16383,16384,16385,20000,21503,21504,21505,32769,43009,50000,65537,86017,100000,131073,200000,262145]
shapes=[(n,n) for n in balanced]+[(65536,n) for n in [1,2,3,16,64,1024,8192,16384,32768,49152,65535]]+[(20000,17001)]
c=D/'bigint53-pinned.so';b=D/'baseline-bigint.so'
S.run(['gcc','-O2',R/'benchmarks/r146/paired.c','-ldl','/usr/lib/x86_64-linux-gnu/libgmp.so.10','-o',D/'paired-final'],check=True)
for f in [c,b]:assert f.exists(),f
manifest=dict(scope='native multiplication library, ordinary full-width random operands, not source compiler or NumPy operation parity',shapes=shapes,process_runs=2,input_seeds=5,trials_per_seed=5,warmups=2,batch_target_ns=20000000,affinity_cpu=0,clock='CLOCK_MONOTONIC_RAW',gmp='6.3.0 mpn_mul',candidate_object_sha256=hashlib.sha256((D/'bigint53-pinned.o').read_bytes()).hexdigest(),baseline_object_sha256=hashlib.sha256((D/'baseline-bigint.o').read_bytes()).hexdigest(),observer_sha256=hashlib.sha256((R/'benchmarks/r146/paired.c').read_bytes()).hexdigest(),implementation_ids={'0':'R145 compact (balanced only)','1':'R146 speed','2':'GMP','3':'R146 speed A/A'},scratch='Kru queried caller reservation; GMP UNKNOWN',cycles='UNKNOWN',instructions='UNKNOWN',energy='UNKNOWN',gmp_algorithm='UNKNOWN',host=platform.uname()._asdict(),start_utc=time.strftime('%Y-%m-%dT%H:%M:%SZ',time.gmtime()))
(E/'benchmark-manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
order=list(enumerate(shapes))
for run in range(2):
 for idx,(an,bn) in (order if run==0 else list(reversed(order))):
  p=E/f'final-p{run}-{an}-{bn}.csv';log=E/f'final-p{run}-{an}-{bn}.log'
  with p.open('w') as out,log.open('w') as err:
   S.run(['taskset','-c','0',D/'paired-final',c,b,str(an),str(bn),'5','5'],stdout=out,stderr=err,check=True)
  rows=list(csv.DictReader(p.open()));assert len(rows)==(100 if an==bn else 75)
  assert all(x['scratch_bytes']=='UNKNOWN' for x in rows if x['implementation']=='2')
  print('PASS paired',run,an,bn,flush=True)
manifest['finish_utc']=time.strftime('%Y-%m-%dT%H:%M:%SZ',time.gmtime());(E/'benchmark-manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
