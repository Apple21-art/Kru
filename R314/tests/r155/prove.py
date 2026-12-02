"""SMT proofs of the register arithmetic lowering, not a whole ISA/division proof.
Published reciprocal preconditions/theorem remain separate from these lemmas.
"""
from pathlib import Path
import z3 as z,json
rows=[]
for w in [8,16,32,64]:
 h,l,hi,lo,d,q,r,frac=z.BitVecs('h l hi lo d q r frac',w)
 def prove(name,a,b):
  s=z.Solver();s.set(timeout=30000);s.add(a!=b);out=str(s.check());assert out=='unsat',(w,name,out);rows.append(dict(width=w,lemma=name,result=out))
 # MUL yields hi:lo. ADD low,l + ADC high,h forms this pair modulo B^2.
 low=z.ZeroExt(1,lo)+z.ZeroExt(1,l);carry=z.Extract(w,w,low);ah=hi+h+z.ZeroExt(w-1,carry)
 prove('add-adc-pair',z.Concat(ah,z.Extract(w-1,0,low)),z.Concat(hi,lo)+z.Concat(h,z.BitVecVal(0,w))+z.ZeroExt(w,l))
 mask=z.If(z.UGT(r,frac),z.BitVecVal((1<<w)-1,w),z.BitVecVal(0,w));qm=q+mask;rm=r+(mask&d)
 prove('first-correction-quotient',qm,z.If(z.UGT(r,frac),q-1,q));prove('first-correction-remainder',rm,z.If(z.UGT(r,frac),r+d,r))
 prove('cmovc-first-remainder',z.If(z.ULT(frac,r),r+d,r),rm);prove('sbb-first-quotient',q-z.If(z.ULT(frac,r),z.BitVecVal(1,w),z.BitVecVal(0,w)),qm)
 borrow=z.ULT(r,d);prove('cmovnc-remainder',z.If(borrow,r,r-d),z.If(z.UGE(r,d),r-d,r));prove('sbb-minus-one-quotient',q-z.BitVecVal((1<<w)-1,w)-z.If(borrow,z.BitVecVal(1,w),z.BitVecVal(0,w)),z.If(z.UGE(r,d),q+1,q))
print(json.dumps(dict(scope='28 universal bit-vector lemmas for carry/mask/correction lowering. Does not prove reciprocal theorem, decoding, ABI, or arbitrary programs.',solver=z.get_version_string(),lemmas=rows)))
