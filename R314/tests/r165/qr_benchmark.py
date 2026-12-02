#!/usr/bin/env python3
"""Four-way native QR observer, no Python dispatch inside timed loops."""
from pathlib import Path
from baseline import baseline_root

import argparse,hashlib,json,os,subprocess as S,tempfile
R=Path(__file__).resolve().parents[2]
p=argparse.ArgumentParser();p.add_argument('--run',action='store_true');p.add_argument('--iterations',type=int,default=1000);p.add_argument('--samples',type=int,default=7);p.add_argument('--shapes',default='8x4,17x9,32x16,64x32,65x33,128x32');a=p.parse_args()
sha=lambda b:hashlib.sha256(b).hexdigest()
env=dict(os.environ,OPENBLAS_NUM_THREADS='1',OMP_NUM_THREADS='1',MKL_NUM_THREADS='1',BLIS_NUM_THREADS='1')
with tempfile.TemporaryDirectory(prefix='kru-qr165-bench-') as td:
 relative='runtime/science164/libkru_science164.o.hex'
 d=Path(td);raw={name:bytes.fromhex((root/relative).read_text()) for name,root in [('r165',R),('r164',baseline_root(required=(relative,)))]}
 for name,b in raw.items():(d/(name+'.o')).write_bytes(b)
 rename=['objcopy']
 for op in ['factor','solve','apply','thin_q']:rename+=['--redefine-sym',f'kru_sci164_qr_{op}=r164_qr_{op}']
 S.run(rename+[str(d/'r164.o')],check=True)
 cmd=['cc','-O2','-std=c11','-Wall','-Wextra','-Werror','-I'+str(R/'include'),str(R/'tests/r165/qr_benchmark.c'),str(d/'r164.o'),str(d/'r165.o'),'-l:liblapack.so.3','-l:libblas.so.3','-lm','-o',str(d/'observer')];S.run(cmd,check=True)
 libs={}
 for line in S.check_output(['ldd',str(d/'observer')],text=True).splitlines():
  parts=line.split()
  if len(parts)>2 and parts[1]=='=>' and ('blas' in parts[0] or 'lapack' in parts[0]):
   q=Path(parts[2]).resolve();libs[parts[0]]=dict(path=str(q),sha256=sha(q.read_bytes()))
 results=[]
 for shape in a.shapes.split(','):
  m,n=shape.split('x');results.append(json.loads(S.check_output([d/'observer',m,n,str(a.iterations if a.run else 0),str(a.samples)],env=env,text=True)))
 report=dict(status='PASS',mode='timing' if a.run else 'verification_only',cpu=next(s.split(':',1)[1].strip() for s in Path('/proc/cpuinfo').read_text().splitlines() if s.startswith('model name')),affinity=sorted(os.sched_getaffinity(0)),objects={k:dict(bytes=len(b),sha256=sha(b)) for k,b in raw.items()},observer_sha256=sha((R/'tests/r165/qr_benchmark.c').read_bytes()),compiler=S.check_output(['cc','--version'],text=True).splitlines()[0],libraries=libs,threads={k:env[k] for k in ['OPENBLAS_NUM_THREADS','OMP_NUM_THREADS','MKL_NUM_THREADS','BLIS_NUM_THREADS']},method='Rotating four-way native batches R164/R165/R165 A-A/reference LAPACK; indirect ABI dispatch matched for both Kru releases. Exactly same row-major inputs and baseline compact factors; preallocated work. LAPACK destructive-input copy included, layout packing outside timing. Both Kru APIs include validation, finite scans, workspace and atomic commit. Native CLOCK_MONOTONIC_RAW; Python not in kernel loop. Single host, descriptive medians, no confidence interval or energy claim.',results=results)
 out=R/'docs/evidence/r165/qr'/('benchmark.json' if a.run else 'benchmark-check.json');out.parent.mkdir(parents=True,exist_ok=True);out.write_text(json.dumps(report,indent=2)+'\n');print(json.dumps(report))
