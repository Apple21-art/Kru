"""Actual-input zero-quotient guard and auxiliary provisional-bound lemmas."""
import z3 as z,json
rows=[]
for w in [2,4,8,16,32,64,128,256,512]:
 A=z.BitVec('A',3*w);B=z.BitVec('B',2*w);s=z.Solver();s.set(timeout=30000);hi=z.Extract(2*w-1,w,B);upper=z.Extract(3*w-1,w,A);s.add(z.Extract(2*w-1,2*w-1,B)==1,z.ULT(upper,z.ZeroExt(w,hi)));s.add(z.Or(z.Extract(3*w-1,2*w,A)!=0,z.UGE(z.Extract(2*w-1,0,A),B)));r=str(s.check());assert r=='unsat',(w,r);rows.append(dict(block_bits=w,result=r))
for w in [2,4,8,16,32,64,128,256,512]:
 A=z.BitVec('actual_A',3*w);B=z.BitVec('actual_B',2*w);s=z.Solver();s.set(timeout=30000);s.add(z.Extract(3*w-1,2*w,A)==0,z.ULT(z.Extract(2*w-1,0,A),B),z.UGE(A,z.ZeroExt(w,B)));r=str(s.check());assert r=='unsat';rows.append(dict(block_bits=w,guard='actual input comparison',result=r))
print(json.dumps(dict(scope='9provisional-bound lemmas and9actual-guard lemmas showA<B;therefore q=0,r=A. This is a bitvector lemma,not a whole ISA proof.',solver=z.get_version_string(),lemmas=rows)))
