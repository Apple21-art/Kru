"""Algorithm-level bit-vector obligations; not a machine-ISA proof."""
from pathlib import Path
import z3 as Z,json
R=Path(__file__).resolve().parents[2];checks=[]
def prove(name,a,b):
 s=Z.Solver();s.set(timeout=5000);s.add(Z.Or(*[Z.simplify(x,bv_sort_ac=True)!=Z.simplify(y,bv_sort_ac=True) for x,y in zip(a,b)]));assert s.check()==Z.unsat,name;checks.append(name);print(name,'UNSAT',flush=True)
def rr(a,n):return Z.RotateRight(a,n)
def s0(a):return rr(a,7)^rr(a,18)^Z.LShR(a,3)
def s1(a):return rr(a,17)^rr(a,19)^Z.LShR(a,10)
def round_(s,k,w):
 a,b,c,d,e,f,g,h=s;t1=h+(rr(e,6)^rr(e,11)^rr(e,25))+((e&f)^((~e)&g))+k+w;t2=(rr(a,2)^rr(a,13)^rr(a,22))+((a&b)^(a&c)^(b&c));return [t1+t2,a,b,c,d+t1,e,f,g]
x=Z.BitVec('x',32);prove('chained Sigma1 rotations',[rr(x,6)^rr(x,11)^rr(rr(x,11),14)],[rr(x,6)^rr(x,11)^rr(x,25)]);prove('chained Sigma0 rotations',[rr(x,2)^rr(x,13)^rr(rr(x,13),9)],[rr(x,2)^rr(x,13)^rr(x,22)])
w=list(Z.BitVecs(' '.join('w'+str(i) for i in range(16)),32));ring=w.copy()
for t in range(16,64):
 w.append(s1(w[t-2])+w[t-7]+s0(w[t-15])+w[t-16]);j=t%8;base=(t//8*8)&8
 # Model exactly the half-ring addressing/xor choices in the assembler macro.
 idx=base^(8 if j==7 else 0);v=s0(ring[idx+((j+1)&7)])
 if j==7:idx^=8
 v+=ring[idx+j]
 if j!=7:idx^=8
 v+=ring[idx+((j+9)&7)]
 if 2<=j<=6:idx^=8
 v+=s1(ring[idx+((j+14)&7)])
 if j<=1:idx^=8
 assert idx==base
 prove('rolling W'+str(t),[v],[w[t]]);ring[idx+j]=w[t] # induction: use the established equality in later rounds
a,b,c=Z.BitVecs('aa bb cc',32);prove('Ch Boolean identity',[c^(a&(b^c))],[(a&b)^((~a)&c)]);prove('Maj Boolean identity',[(a&b)^(c&(a^b))],[(a&b)^(a&c)^(b&c)])
s=list(Z.BitVecs('a b c d e f g h',32));physical=s.copy();logical=s.copy();keys=Z.BitVecs(' '.join('k'+str(i) for i in range(8)),32);words=Z.BitVecs(' '.join('m'+str(i) for i in range(8)),32)
for t in range(8):
 logical=round_(logical,keys[t],words[t]);ids=[(i-t)%8 for i in range(8)];a,b,c,d,e,f,g,h=[physical[i] for i in ids];t1=h+(rr(e,6)^rr(e,11)^rr(e,25))+((e&f)^((~e)&g))+keys[t]+words[t];t2=(rr(a,2)^rr(a,13)^rr(a,22))+((a&b)^(a&c)^(b&c));physical[ids[3]]=d+t1;physical[ids[7]]=t1+t2;prove('round rename '+str(t),[physical[i] for i in [(j-t-1)%8 for j in range(8)]],logical)
prove('eight rounds restore register roles',physical,logical)
# Non-equivalent model mutants must produce concrete counterexamples.
q=Z.Solver();q.add((rr(x,6)^rr(x,11)^rr(x,24))!=(rr(x,6)^rr(x,11)^rr(x,25)));assert q.check()==Z.sat
out={'solver':Z.get_version_string(),'scope':'32-bit algorithm equations, half-ring indexes and eight-round physical permutation; not proof of emitted bytes, ABI or full hash API','proven':checks,'known_bad_sigma_mutant':'SAT counterexample found'}
(R/'evidence/r151/bit-vector-proofs.json').write_text(json.dumps(out,indent=2)+'\n');print('Algorithm bit-vector obligations PASS:',len(checks),'and known bad rule rejected')
