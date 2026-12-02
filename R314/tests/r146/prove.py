#!/usr/bin/env python3
"""Development-only SMT obligations over the declared integer operation model.
This is not an instruction decoder, ISA proof or complete compiler proof.
"""
from pathlib import Path
import json,time
from z3 import Int,Solver,Or,If,unsat
R=Path(__file__).resolve().parents[2];proofs=[];start=time.monotonic()
def prove(name,pre,bad):
 s=Solver();s.set(timeout=30000);s.add(*pre,bad);answer=s.check()
 assert answer==unsat,(name,str(answer),s.model() if str(answer)=='sat' else '')
 proofs.append(dict(name=name,result='UNSAT'))
x=Int('x');D=1<<32
for p,g in [(2130706433,3),(2113929217,5)]:
 # Roots, inverse roots, vector-generation steps, normalization, CRT constants.
 values={1}
 for k in range(1,25):
  w=pow(g,(p-1)//(1<<k),p);v=pow(w,p-2,p)
  values|={w,v,pow(w,8,p),pow(v,8,p),pow(1<<k,p-2,p)}
  if k<=3:values|={pow(w,i,p) for i in range(8)}|{pow(v,i,p) for i in range(8)}
 if p==2113929217:values.add(pow(2130706433,-1,p))
 for w in sorted(values):
  sh=(w*D)//p;q=(x*sh)/D;r=x*w-q*p
  prove('shoup-residual-%d-%d'%(p,w),[x>=0,x<p],Or(r<0,r>=2*p))
 rec=(1<<64)//p;q0=(x*rec)/D;exact=(x*D)/p;r=x*D-q0*p
 prove('dynamic-shoup-%d'%p,[x>=0,x<p],Or(q0>exact,q0<exact-1,r<0,r>=2*p))
 # Canonicalization follows under proven residual bounds and 2p<2^31.
 y=If(x>=p,x-p,x)
 prove('unsigned-single-correction-%d'%p,[x>=0,x<2*p],Or(y<0,y>=p,y!=x%p))
result=dict(proofs=len(proofs),model='unbounded integers with exact nonnegative floor division; fixed field constants',scope='Shoup residual ranges for fixed roots/steps/normalizers/CRT and dynamic factor range, not generic multiplication or emitted x86',elapsed_seconds=time.monotonic()-start,results=proofs)
(R/'evidence/r146/proofs.json').write_text(json.dumps(result,indent=2)+'\n');print('PASS',len(proofs),'SMT obligations',round(result['elapsed_seconds'],2),'seconds')
