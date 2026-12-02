"""Development-only arithmetic lemmas, not a proof of x86 encoding/whole ABI."""
import json
from z3 import *
rows=[]
for w in [8,16,32,64]:
 # Exact finite-word semantics via integer quotient/remainder. A direct
 # bit-blasted 64-bit subtraction identity timed out; UNKNOWN is not proof.
 B=1<<w;u,lo,h,cf,of=Ints('u lo h cf of')
 first=B-1-u+lo+cf;f=first/B
 second=first%B+h+of;o=second/B
 total=B-1-u+lo+h+cf+of
 result=B-1-second%B;expected=(u-lo-h-cf-of)%B
 s=Solver();s.set(timeout=10000)
 s.add(0<=u,u<B,0<=lo,lo<B,0<=h,h<B,0<=cf,cf<=1,0<=of,of<=1)
 s.add(Or(result!=expected,f+o!=total/B))
 status=s.check();assert status==unsat,(w,status,s.reason_unknown())
 rows.append({'width':w,'two_flag_recurrence':'UNSAT','model':'exact finite-word integer div/mod'})
 # Carry bound uses an abstract exact product P <= q*(B-1), avoiding a
 # shared multiplication implementation. It proves the final merge fits.
 B=1<<w;q,c,p,x=Ints('q c p x');s=Solver();s.set(timeout=10000)
 s.add(0<=q,q<B,0<=c,c<=q,0<=p,p<=q*(B-1),0<=x,x<B)
 next_c=(p+c+B-1-x)/B
 s.add(Or(next_c<0,next_c>q));status=s.check();assert status==unsat,(w,status,s.reason_unknown())
 rows.append({'width':w,'carry_le_q':'UNSAT'})
# Exhaust a reduced-radix full multi-limb recurrence independently of Z3.
count=0;B=4
for n in [1,2,3]:
 for q in range(B):
  for v in range(B**n):
   for u in range(B**(n+1)):
    out=0;h=cf=of=0
    for i in range(n):
     ui=(u//B**i)%B;vi=(v//B**i)%B;hi,lo=divmod(q*vi,B)
     cf,t=divmod(B-1-ui+lo+cf,B);of,t=divmod(t+h+of,B)
     out+=(B-1-t)*B**i;h=hi
    c=h+cf+of;assert c<=q
    top=u//B**n;out+=((top-c)%B)*B**n
    assert out==(u-q*v)%B**(n+1) and (top<c)==(u-q*v<0)
    count+=1
print(json.dumps({'solver':get_version_string(),'lemmas':rows,'exhaustive_radix4_products':count,'scope':'two-flag arithmetic recurrence and carry bound; no ISA encoding, CPUID, or unbounded program proof'}))
