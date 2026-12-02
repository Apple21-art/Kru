#!/usr/bin/env python3
"""Small development lemmas for the new unsigned modular kernels.
Not a compiler, ISA, primality-witness, or whole-library proof.
"""
from pathlib import Path
import json
import z3 as z
R=Path(__file__).resolve().parents[2]
rows=[]
def prove(name,assumptions,conclusion):
 s=z.Solver();s.set(timeout=15000);s.add(*assumptions,z.Not(conclusion));r=s.check()
 assert r==z.unsat,(name,str(r),s.model() if r==z.sat else s.reason_unknown())
 rows.append(dict(lemma=name,result=str(r)))
a,b,m=z.BitVecs('a b m',64)
ext=lambda x:z.ZeroExt(1,x)
x,y,M=ext(a),ext(b),ext(m)
assume=[z.UGT(m,0),z.ULT(a,m),z.ULT(b,m)]
add=z.If(z.UGE(a,m-b),a-(m-b),a+b)
sub=z.If(z.UGE(a,b),a-b,m-(b-a))
prove('reduced-add-exact-without-u64-overflow',assume,ext(add)==z.If(z.UGE(x+y,M),x+y-M,x+y))
prove('reduced-add-stays-below-modulus',assume,z.ULT(add,m))
prove('reduced-sub-exact',assume,ext(sub)==z.If(z.UGE(a,b),x-y,M-(y-x)))
prove('reduced-sub-stays-below-modulus',assume,z.ULT(sub,m))
# Doubling-and-add proof over exact integers, one parity bit at a time.
r,xv,modv,t=z.Ints('r x mod t')
for bit in [0,1]:
 for kr in [0,1]:
  for kx in [0,1]:
   # Branch corrections each subtract modulus at most once. With parity0
   # no accumulated add occurs, hence kr must be0.
   if bit==0 and kr:continue
   rp=r+bit*xv-kr*modv;xp=2*xv-kx*modv;yv=2*t+bit
   constraints=[modv>0,r>=0,r<modv,xv>=0,xv<modv,t>=0,
                rp>=0,rp<modv,xp>=0,xp<modv]
   prove(f'mul-loop-congruence-parity{bit}-add{kr}-double{kx}',constraints,
         r+xv*yv-(rp+xp*t)==modv*(kr+kx*t))
report=dict(status='PASS',lemmas=rows,assumptions='Mapped typed spans and default arithmetic are separate obligations; bitvector add/sub operates on reduced inputs m>0; mul induction uses exact integer algebra and validated branch corrections.',limits='Does not verify parser/SSA/machine code, full loop termination, Miller–Rabin witness sufficiency, or transcendental accuracy.')
p=R/'evidence/r160/discrete';p.mkdir(parents=True,exist_ok=True);(p/'proofs.json').write_text(json.dumps(report,indent=2)+'\n')
print(json.dumps(report))
