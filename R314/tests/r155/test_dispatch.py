"""Recursive work must be avoided for short quotient blocks; legacy storage legal."""
from pathlib import Path
import ctypes as C,subprocess as S,tempfile,unittest,random
R=Path(__file__).resolve().parents[2];U=C.c_uint64;Z=C.c_size_t;P=C.POINTER(U)
class Dispatch(unittest.TestCase):
 def test_half_block_gate_and_legacy_storage(self):
  with tempfile.TemporaryDirectory() as td:
   d=Path(td);S.run([R/'kru','bigint53-object',d/'a.o'],check=True,capture_output=True);S.run(['ld','-shared','-o',d/'a.so',d/'a.o'],check=True);l=C.CDLL(str(d/'a.so'));q=l.kru_big53_fast_div_scratch_limbs;q.argtypes=[Z,Z];q.restype=Z;f=l.kru_big53_udivrem_compact;f.argtypes=[P,Z,P,Z,P,Z,P,Z,P,Z];f.restype=C.c_int;g=random.Random(1555)
   for n in [128,129,257,513,1025]:
    for diff in [n//4,n//2-1,n//2,n//2+1,n]:
     need=q(n+diff,n);self.assertEqual(need==0,diff<n//2,(n,diff,'unprofitable recursive short quotient'))
     an=n+diff;a=g.getrandbits(64*an);b=g.getrandbits(64*n)|(1<<(64*n-1));aa=(U*an).from_buffer_copy(a.to_bytes(an*8,'little'));bb=(U*n).from_buffer_copy(b.to_bytes(n*8,'little'));qn=diff+1;qq=(U*qn)();rr=(U*n)();sc=max(an+n+1,need,32*n+an);w=(U*(sc+1))();w[sc]=0x155
     self.assertEqual(f(aa,an,bb,n,qq,qn,rr,n,w,sc),0);self.assertEqual((int.from_bytes(bytes(qq),'little'),int.from_bytes(bytes(rr),'little')),divmod(a,b));self.assertEqual(w[sc],0x155)
 def test_large_quarter_quotient_keeps_recursion(self):
  with tempfile.TemporaryDirectory() as td:
   d=Path(td);S.run([R/'kru','bigint53-object',d/'a.o'],check=True,capture_output=True);S.run(['ld','-shared','-o',d/'a.so',d/'a.o'],check=True);l=C.CDLL(str(d/'a.so'));q=l.kru_big53_fast_div_scratch_limbs;q.argtypes=[Z,Z];q.restype=Z
   for n in [2049,4097,8193,16385]:self.assertGreater(q(n+n//4,n),0,'avoid quadratic fallback for large quotient blocks')
 def test_policy_cap_boundaries(self):
  with tempfile.TemporaryDirectory() as td:
   d=Path(td);S.run([R/'kru','bigint53-object',d/'a.o'],check=True,capture_output=True);S.run(['ld','-shared','-o',d/'a.so',d/'a.o'],check=True);l=C.CDLL(str(d/'a.so'));q=l.kru_big53_fast_div_scratch_limbs;q.argtypes=[Z,Z];q.restype=Z
   for n in [1023,1024,1025,2047,2048,2049,4095,4096,4097]:
    gate=max(n//4,min(n//2,512))
    for diff in [gate-1,gate,gate+1]:self.assertEqual(q(n+diff,n)==0,diff<gate,(n,diff))
if __name__=='__main__':unittest.main()
