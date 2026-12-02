"""Actual exact results under literal capacities; catches retaining/overwriting product storage."""
from pathlib import Path
import ctypes as C, tempfile, unittest, random
from tests.r156.model import load,U,P,Z
R=Path(__file__).resolve().parents[2]
class Budget(unittest.TestCase):
 def check(self,lib,kind,n,cap,a,b):
  an,bn=(2*n,n) if kind==2 else (3*n,2*n)
  aa=(U*an).from_buffer_copy(a.to_bytes(8*an,'little'));bb=(U*bn).from_buffer_copy(b.to_bytes(8*bn,'little'))
  q=(U*n)(*[0x159]*n);r=(U*bn)(*[0x159]*bn);w=(U*(cap+2))();w[0]=w[-1]=0x159
  before=bytes(aa),bytes(bb)
  rc=getattr(lib,'probe'+str(kind))(aa,bb,n,q,r,C.cast(C.byref(w,8),P),cap)
  self.assertEqual(rc,0,f'valid {kind}n division must fit {cap} scratch words')
  self.assertTrue((int.from_bytes(bytes(q),'little'),int.from_bytes(bytes(r),'little'))==divmod(a,b),'full-width quotient/remainder mismatch')
  self.assertEqual(before,(bytes(aa),bytes(bb)));self.assertEqual((w[0],w[-1]),(0x159,0x159))
 def test_divide64_in355_words(self):
  # W2(32)=65, W3(32)=192+2+65=259; second input96+259=355.
  n=64;D=1<<(64*n);g=random.Random(159)
  with tempfile.TemporaryDirectory() as td:
   lib=load(R,Path(td))
   for q in [0,1,D-1,g.getrandbits(64*n)]:
    b=g.getrandbits(64*n)|(D//2);r=g.randrange(b);self.check(lib,2,n,355,b*q+r,b)
 def test_saturated_estimate32_in259_words(self):
  n=32;D=1<<(64*n)
  with tempfile.TemporaryDirectory() as td:
   lib=load(R,Path(td))
   for hi in [D//2,D//2+1,D-1]:
    for lo in [1,D//2,D-1]:
     b=hi*D+lo
     # A2==B1 enters the saturated qhat branch; A1<B0 keeps quotient<D.
     for mid in [0,lo-1]:
      for low in [0,D-1]:self.check(lib,3,n,259,hi*D*D+mid*D+low,b)
 def test_recursive_and_saturated_products(self):
  from tests.r156.model import call
  g=random.Random(1592)
  with tempfile.TemporaryDirectory() as td:
   lib=load(R,Path(td))
   for n in [17,31,32,34,48,64,68,96,128,136,256,272]:
    D=1<<(64*n)
    for hi in [D//2,g.getrandbits(64*n)|(D//2),D-1]:
     for lo in [1,D//2,D-1]:
      b=hi*D+lo
      for a1 in [0,lo-1]:
       call(lib,3,hi*D*D+a1*D+g.getrandbits(64*n),b,n)
      for q in [0,1,D-1,g.getrandbits(64*n)]:
       call(lib,3,b*q+g.randrange(b),b,n)
 def test_public_queries_meet_literal_resource_budget(self):
  g=random.Random(1591)
  with tempfile.TemporaryDirectory() as td:
   lib=load(R,Path(td));query=lib.kru_big53_fast_div_scratch_limbs;query.argtypes=[Z,Z];query.restype=Z
   f=lib.kru_big53_udivrem_compact;f.argtypes=[P,Z,P,Z,P,Z,P,Z,P,Z];f.restype=C.c_int
   # R158 literal queries76984/598984 less the top-level n*8 only.
   # Deeper savings may be larger; expectations do not read new query logic.
   for an,bn,budget in [(1029,513,72632),(5121,4097,564168)]:
    sc=query(an,bn);self.assertLessEqual(sc*8,budget)
    a=g.getrandbits(64*an)|(1<<(64*an-1));b=g.getrandbits(64*bn)|(1<<(64*bn-1));qn=an-bn+1
    aa=(U*an).from_buffer_copy(a.to_bytes(an*8,'little'));bb=(U*bn).from_buffer_copy(b.to_bytes(bn*8,'little'));q=(U*qn)();r=(U*bn)();w=(U*(sc+2))();w[0]=w[-1]=0x159
    self.assertEqual(f(aa,an,bb,bn,q,qn,r,bn,C.cast(C.byref(w,8),P),sc),0)
    self.assertTrue((int.from_bytes(bytes(q),'little'),int.from_bytes(bytes(r),'little'))==divmod(a,b),'public exact result')
    self.assertEqual((w[0],w[-1]),(0x159,0x159))
if __name__=='__main__':unittest.main()
