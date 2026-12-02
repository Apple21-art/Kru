"""Composition and non-overlap lemmas for destination-based BZ scheduling."""
import json,z3 as z
rows=[]
for bits in [2,4,8,16,32,64,128,256]:
 D=1<<bits;B,H,L,A,a0,qh,rh,ql,rl=z.Ints('B H L A a0 qh rh ql rl')
 s=z.Solver();s.set(timeout=10000)
 s.add(D<=B,B<D*D,0<=a0,a0<D,0<=qh,qh<D,0<=ql,ql<D,0<=rh,rh<B,0<=rl,rl<B)
 s.add(H==qh*B+rh,L==rh*D+a0,L==ql*B+rl,A==H*D+a0)
 s.add(z.Or(A!=(qh*D+ql)*B+rl,qh*D+ql>=D*D))
 status=s.check();assert status==z.unsat,(bits,status,s.reason_unknown())
 rows.append(dict(block_bits=bits,composition='UNSAT'))
m,W,cap=z.Ints('m W cap');s=z.Solver();s.add(m>0,W>=0,cap>=3*m+W)
i,j=z.Ints('i j');s.add(z.Or(z.And(0<=i,i<m,m<=i,i<2*m),z.And(0<=j,j<3*m,3*m<=j,j<3*m+W),3*m+W>cap))
assert s.check()==z.unsat;rows.append(dict(word_intervals='UNSAT'))
print(json.dumps(dict(solver=z.get_version_string(),lemmas=rows,scope='Exact block quotient/remainder composition and abstract word-interval separation; assumes child semantics and disjoint q/r/work/input regions with checked address bounds. Not a whole x86/ABI proof.')))
