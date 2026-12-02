"""Literal scratch budget catches retaining private qhi/rhi/qlo/rlo arrays."""
from pathlib import Path
import ctypes as C,tempfile,unittest,random
from tests.r156.model import load,call,U,P,Z
R=Path(__file__).resolve().parents[2]
class Budget(unittest.TestCase):
 def test_divide64_in419_limbs(self):
  # Hand derivation: W2(32)=65, W3(32)=258+65=323; temp96+323=419.
  n=64;cap=419;radix=1<<(64*n);g=random.Random(158)
  with tempfile.TemporaryDirectory() as td:
   lib=load(R,Path(td));f=lib.probe2
   for qv in [0,1,radix-1,g.getrandbits(64*n)]:
    bv=g.getrandbits(64*n)|(radix>>1);rv=g.randrange(bv);av=bv*qv+rv
    a=(U*(2*n)).from_buffer_copy(av.to_bytes(16*n,'little'));b=(U*n).from_buffer_copy(bv.to_bytes(8*n,'little'))
    q=(U*n)(*[0x158]*n);r=(U*n)(*[0x158]*n);work=(U*(cap+2))();work[0]=work[-1]=0x158
    wp=C.cast(C.byref(work,8),P);before=bytes(a),bytes(b)
    self.assertEqual(f(a,b,n,q,r,wp,cap),0,'correct division must fit419 scratch limbs')
    self.assertTrue((int.from_bytes(bytes(q),'little'),int.from_bytes(bytes(r),'little'))==(qv,rv),'full quotient/remainder mismatch')
    self.assertEqual(before,(bytes(a),bytes(b)));self.assertEqual((work[0],work[-1]),(0x158,0x158))
 def test_recursive_halves_preserve_every_output_limb(self):
  g=random.Random(1585)
  with tempfile.TemporaryDirectory() as td:
   lib=load(R,Path(td))
   for n in [34,36,48,62,64,68,96,128,136,256,272,512]:
    D=1<<(64*n)
    for bv in [D-1,D//2,g.getrandbits(64*n)|(D//2)]:
     for qv in [0,1,D-1,g.getrandbits(64*n),g.getrandbits(32*n),D//2]:
      rv=g.randrange(bv);call(lib,2,bv*qv+rv,bv,n)
 def test_exact_public_query_fits_and_stays_within_budget(self):
  g=random.Random(1586)
  with tempfile.TemporaryDirectory() as td:
   lib=load(R,Path(td));f=lib.kru_big53_udivrem_compact;f.argtypes=[P,Z,P,Z,P,Z,P,Z,P,Z];f.restype=C.c_int
   query=lib.kru_big53_fast_div_scratch_limbs;query.argtypes=[Z,Z];query.restype=Z
   for an,bn,budget in [(1029,513,89224),(5121,4097,702616)]:
    a=g.getrandbits(64*an)|(1<<(64*an-1));b=g.getrandbits(64*bn)|(1<<(64*bn-1));sc=query(an,bn)
    self.assertLessEqual(sc*8,budget)
    aa=(U*an).from_buffer_copy(a.to_bytes(an*8,'little'));bb=(U*bn).from_buffer_copy(b.to_bytes(bn*8,'little'))
    qn=an-bn+1;q=(U*qn)();r=(U*bn)();w=(U*(sc+2))();w[0]=w[-1]=0x158
    self.assertEqual(f(aa,an,bb,bn,q,qn,r,bn,C.cast(C.byref(w,8),P),sc),0)
    self.assertTrue((int.from_bytes(bytes(q),'little'),int.from_bytes(bytes(r),'little'))==divmod(a,b),'full public quotient/remainder mismatch')
    self.assertEqual((w[0],w[-1]),(0x158,0x158))
if __name__=='__main__':unittest.main()
