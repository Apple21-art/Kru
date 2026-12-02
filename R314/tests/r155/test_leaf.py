"""Exercise the private normalized leaf at its exact smaller workspace boundary."""
from pathlib import Path
import ctypes as C,subprocess as S,tempfile,unittest,random
R=Path(__file__).resolve().parents[2];U=C.c_uint64;P=C.POINTER(U);Z=C.c_size_t;MASK=(1<<64)-1
class Leaf(unittest.TestCase):
 def test_normalized_leaf(self):
  with tempfile.TemporaryDirectory() as td:
   d=Path(td);src=d/'leaf.c';src.write_text('#include "'+str(R/'runtime/bigint53/kru_bigint53.c')+'"\nint observe_leaf155(const limb*a,const limb*b,size_t n,limb*q,limb*r,limb*w,size_t cap){return bz_2n(a,b,n,q,r,w,cap);}\n')
   so=d/'a.so';S.run(['gcc','-O2','-march=x86-64','-mtune=generic','-shared','-fPIC',src,'-o',so],check=True,capture_output=True);lib=C.CDLL(str(so));f=lib.observe_leaf155;f.argtypes=[P,P,Z,P,P,P,Z];f.restype=C.c_int;g=random.Random(155)
   for n in range(1,33):
    B=1<<(64*n)
    for k in range(24):
     b=[B//2,B//2+1,B-1,g.randrange(B//2,B)][k%4];a=(b-1)*B+(B-1) if k%3==0 else g.randrange(b*B);aa=(U*(2*n)).from_buffer_copy(a.to_bytes(16*n,'little'));bb=(U*n).from_buffer_copy(b.to_bytes(8*n,'little'));q=(U*n)(*[0x155]*n);r=(U*n)(*[0x155]*n);need=2*n+1;w=(U*(need+2))(*[0x155]*(need+2));wp=C.cast(C.byref(w,8),P);before=bytes(aa),bytes(bb)
     self.assertEqual(f(aa,bb,n,q,r,wp,need),0,(n,k,'redundant public leaf workspace'))
     self.assertEqual((int.from_bytes(bytes(q),'little'),int.from_bytes(bytes(r),'little')),divmod(a,b));self.assertEqual((w[0],w[-1]),(0x155,0x155));self.assertEqual((bytes(aa),bytes(bb)),before)
     snapshots=bytes(q),bytes(r),bytes(w);self.assertEqual(f(aa,bb,n,q,r,wp,need-1),-4);self.assertEqual((bytes(q),bytes(r),bytes(w)),snapshots)
if __name__=='__main__':unittest.main()
