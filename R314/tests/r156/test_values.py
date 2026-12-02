from pathlib import Path
import tempfile,unittest,random,ctypes as C
from tests.r156.model import load,call,R,U,P
class Values(unittest.TestCase):
 def test_recursive_boundaries_and_poisoned_suffix(self):
  with tempfile.TemporaryDirectory() as td:
   l=load(R,Path(td));g=random.Random(156)
   for n in list(range(1,34))+[48,64,128,256]:
    # Odd recursive n>leaf is outside the private contract.
    if n>32 and (n&(n-1)) and n!=48:continue
    for kind in [2,3]:
     B=1<<(64*n);bn=n if kind==2 else 2*n;b=(1<<(64*bn))-g.randrange(1,100)
     for a in [0,1,b-1,b,b+1,b*B-1,g.randrange(b*B)]+([b*(1<<(64*min(n-1,2)))+1] if n>1 else []):call(l,kind,a,b,n)
 def test_zero_shortcut_keeps_capacity_failure_atomic(self):
  with tempfile.TemporaryDirectory() as td:
   l=load(R,Path(td));n=32;q=(U*n)(*[0x156]*n);r=(U*(2*n))(*[0x156]*(2*n));w=(U*(8*n+2))(*[0x156]*(8*n+2));snap=bytes(q),bytes(r),bytes(w)
   # n32 local storage is32+33+64+65=194words after product reuse.
   #193 is insufficient; use valid zero-dividend inputs so future layout
   #changes produce a normal assertion failure rather than null-pointer UB.
   a=(U*(3*n))();b=(U*(2*n))();b[-1]=1<<63
   self.assertEqual(l.probe3(a,b,n,q,r,w,193),-4);self.assertEqual((bytes(q),bytes(r),bytes(w)),snap)
 def test_reduced_radix_quotient_width(self):
  for n in [1,2,3]:
   B=4**n
   for b in range(B//2,B):
    for a in range(b*B):
     used=(a.bit_length()+1)//2;qn=min(n,max(1,used-n+1));self.assertLess(a//b,4**qn)
if __name__=='__main__':unittest.main()
