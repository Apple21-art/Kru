"""Development lemmas for product lifetime reuse; child arithmetic is assumed."""
import json,z3 as z
rows=[]
for bits in [2,4,8,16,32,64,128,256]:
 D=1<<bits;h,a0,b1,b0,q,p1,p0,rh=z.Ints('h a0 b1 b0 q p1 p0 rh')
 s=z.Solver();s.set(timeout=10000);s.add(p1==q*b1,p0==q*b0,rh==h-p1)
 s.add(rh*D+a0-p0 != h*D+a0-q*(b1*D+b0))
 status=s.check();assert status==z.unsat,(bits,status,s.reason_unknown());rows.append(dict(block_bits=bits,residual_composition='UNSAT'))
n,w,c,i=z.Ints('n w c i');starts=[0,n,2*n+1,4*n+1];ends=[n,2*n+1,4*n+1,6*n+2]
s=z.Solver();s.add(n>0,w>=0,c>=6*n+2+w)
bad=[z.And(starts[a]<=i,i<ends[a],starts[b]<=i,i<ends[b]) for a in range(4) for b in range(a+1,4)]
s.add(z.Or(*bad,ends[-1]+w>c));assert s.check()==z.unsat;rows.append(dict(work_intervals='UNSAT'))
k=z.Int('k');mem=z.Array('before',z.IntSort(),z.IntSort());p=z.Array('new_product',z.IntSort(),z.IntSort())
after=z.Lambda(k,z.If(z.And(2*n+1<=k,k<4*n+1),p[k],mem[k]))
s=z.Solver();s.add(n>0,n<=i,i<2*n+1,z.Select(after,i)!=mem[i]);assert s.check()==z.unsat;rows.append(dict(saved_remainder_survives_product_write='UNSAT'))
print(json.dumps(dict(solver=z.get_version_string(),lemmas=rows,scope='Exact block residual composition and abstract word-range/non-interference lemmas. Assumes child products/division, bounded disjoint caller spans and residual saved before overwrite. Not a full ISA, division-algorithm or compiler proof.')))
