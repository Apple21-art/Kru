from pathlib import Path
import ctypes as C,os,subprocess as S,tempfile,unittest,random,math,struct
from fractions import Fraction
from tests.r152.test_matrix import View,make,ordered,val
R=Path(__file__).resolve().parents[2]
class Residual(unittest.TestCase):
 @classmethod
 def setUpClass(cls):
  cls.tmp=tempfile.TemporaryDirectory();d=Path(cls.tmp.name);s=Path(os.environ.get('KRU_LA152_SOURCE',str(R/'runtime/linalg152/linalg152.S'))).read_text()
  for label in ('.cell_vector:','.cv_fma:','.cv_one_fma:'):s=s.replace(label,label+'\n inc qword ptr [rip+la154_'+('entries' if label=='.cell_vector:' else 'fma')+']',1)
  s+='\n.global la154_detect\n.set la154_detect,.detect512\n.global la154_cache\n.set la154_cache,.cpu512\n.data\n.balign 8\n.global la154_entries,la154_fma\n.protected la154_entries,la154_fma\nla154_entries: .quad 0\nla154_fma: .quad 0\n'
  (d/'la.S').write_text(s);S.run(['as','--64','-o',d/'la.o',d/'la.S'],check=True,capture_output=True);S.run(['ld','-shared','-z','noexecstack','-o',d/'la.so',d/'la.o'],check=True,capture_output=True);cls.lib=C.CDLL(str(d/'la.so'));cls.f=cls.lib.kru_la_f64_matmul;cls.f.argtypes=[C.POINTER(View)]*3+[C.c_void_p,C.c_size_t,C.c_uint];cls.lib.la154_detect.restype=C.c_int;cls.isa=cls.lib.la154_detect();cls.entries=C.c_uint64.in_dll(cls.lib,'la154_entries')
 @classmethod
 def tearDownClass(cls):cls.tmp.cleanup()
 def call(self,c,a,b,f=0,w=None):return self.f(C.byref(c),C.byref(a),C.byref(b),w,16384 if w is not None else 0,f)
 def ones(self,m,n,k):
  a,ab=make(m,k);b,bb=make(k,n);c,cb=make(m,n)
  for q in range(len(ab)):ab[q]=1
  for q in range(len(bb)):bb[q]=1
  return a,ab,b,bb,c,cb
 def test_shared_rows(self):
  if self.isa!=2:self.skipTest('physicalAVX512required')
  a,ab,b,bb,c,cb=self.ones(8,17,33)
  for f in (0,1):
   self.entries.value=0;self.assertEqual(self.call(c,a,b,f),0);self.assertEqual(self.entries.value,1);self.assertTrue(all(val(c,cb,i,j)==33 for i in range(8) for j in range(17)))
 def test_narrow_dispatch(self):
  if self.isa!=2:self.skipTest('physicalAVX512required')
  for n in range(2,8):
   a,ab,b,bb,c,cb=self.ones(17,n,65);self.entries.value=0;self.assertEqual(self.call(c,a,b),0);self.assertEqual(self.entries.value,3);self.assertTrue(all(val(c,cb,i,j)==65 for i in range(17) for j in range(n)));self.entries.value=0;self.assertEqual(self.call(c,a,b,2),0);self.assertEqual(self.entries.value,0)
 def test_widths_rows_and_holes(self):
  for m in range(1,10):
   for n in range(2,34):
    k=3 if n%2 else 17;a,ab=make(m,k,rs=(-1 if m%2 else 1)*(2*k+3),cs=2,seed=m);b,bb=make(k,n,rs=n+5,seed=n);c,cb=make(m,n,rs=(-1 if n%3 else 1)*(n+7),seed=154);aa=bytes(ab);bs=bytes(bb);before=bytes(cb);want=ordered(a,ab,b,bb);touched={c.origin+i*c.rs+j for i in range(m) for j in range(n)}
    for f in (0,1):
     self.assertEqual(self.call(c,a,b,f),0)
     for i in range(m):
      for j in range(n):self.assertEqual(val(c,cb,i,j),want[i][j])
     for q in range(len(cb)):
      if q not in touched:self.assertEqual(bytes(cb)[q*8:q*8+8],before[q*8:q*8+8])
    self.assertEqual(bytes(ab),aa);self.assertEqual(bytes(bb),bs)
 def test_guards(self):
  p=S.run(['python3','-m','tests.r154.guard'],cwd=R,capture_output=True,timeout=60);self.assertEqual(p.returncode,0,(p.returncode,p.stderr[-1200:]))
 def test_fma_feature(self):
  if self.isa!=2:self.skipTest('physicalAVX512required')
  cache=C.c_uint32.in_dll(self.lib,'la154_cache');saved=cache.value;count=C.c_uint64.in_dll(self.lib,'la154_fma')
  try:
   for n in (17,25):
    a,ab,b,bb,c,cb=self.ones(8,n,3)
    for bits,f,expect in ((saved&~4,1,False),(saved,0,False),(saved,1,bool(saved&4))):
     cache.value=bits;count.value=0;self.assertEqual(self.call(c,a,b,f),0);self.assertEqual(count.value>0,expect);self.assertTrue(all(val(c,cb,i,j)==3 for i in range(8) for j in range(n)))
  finally:cache.value=saved
 def test_non_dyadic_and_fma_bound(self):
  g=random.Random(15491)
  for m,n,k in ((1,7,17),(3,9,17),(7,7,65),(7,15,65),(8,17,65),(5,33,129)):
   a,ab=make(m,k,rs=-(2*k+3),cs=2);b,bb=make(k,n,rs=2*n+5,cs=-2);c,cb=make(m,n,rs=-(n+7));w=C.create_string_buffer(16384)
   for buf in (ab,bb):
    for q in range(len(buf)):buf[q]=math.ldexp(g.uniform(-1,1),g.randrange(-30,31))
   want=ordered(a,ab,b,bb);self.assertEqual(self.call(c,a,b,0,w),0)
   for i in range(m):
    for j in range(n):self.assertEqual(struct.pack('d',val(c,cb,i,j)),struct.pack('d',want[i][j]))
   self.assertEqual(self.call(c,a,b,1,w),0)
   for i in range(m):
    for j in range(n):
     terms=[Fraction.from_float(val(a,ab,i,p))*Fraction.from_float(val(b,bb,p,j)) for p in range(k)];exact=sum(terms,Fraction(0));bound=float(sum(abs(x) for x in terms))*4*k*2**-53;self.assertLessEqual(abs(val(c,cb,i,j)-float(exact)),bound+math.ulp(float(exact)))
 def test_special_values(self):
  bits=[0,1<<63,1,(1<<63)|1,0x10000000000000,0x8010000000000000,0x3ff0000000000000,0xbff0000000000000,0x7fefffffffffffff,0xffefffffffffffff,0x7ff0000000000000,0xfff0000000000000,0x7ff8000000000001,0x7ff0000000000001];vs=[struct.unpack('d',struct.pack('Q',x))[0] for x in bits]
  for m,n,k in ((7,7,5),(3,15,5),(8,17,5)):
   a,ab=make(m,k);b,bb=make(k,n);c,cb=make(m,n)
   for q in range(len(ab)):ab[q]=vs[q%len(vs)]
   for q in range(len(bb)):bb[q]=vs[(q*5+3)%len(vs)]
   want=ordered(a,ab,b,bb)
   for f in (0,2):
    self.assertEqual(self.call(c,a,b,f),0)
    for i in range(m):
     for j in range(n):
      v=val(c,cb,i,j);u=want[i][j]
      if math.isnan(u):self.assertTrue(math.isnan(v))
      else:self.assertEqual(struct.pack('d',v),struct.pack('d',u))
if __name__=='__main__':unittest.main()
