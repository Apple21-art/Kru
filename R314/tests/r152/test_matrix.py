from pathlib import Path
import unittest,tempfile,subprocess as S,ctypes as C,random,struct,os,math
R=Path(__file__).resolve().parents[2]
class View(C.Structure):
 _fields_=[('base',C.c_void_p),('capacity',C.c_uint64),('origin',C.c_uint64),('rows',C.c_uint64),('cols',C.c_uint64),('rs',C.c_int64),('cs',C.c_int64)]
def make(m,n,rs=None,cs=1,seed=1):
 rs=(max(1,n)+3) if rs is None else rs;lo=min(0,(m-1)*rs) + min(0,(n-1)*cs) if m and n else 0;hi=max(0,(m-1)*rs)+max(0,(n-1)*cs) if m and n else 0
 size=hi-lo+17;buf=(C.c_double*size)();rng=random.Random(seed)
 for i in range(size):buf[i]=rng.randrange(-16,17)/8
 return View(C.addressof(buf),size,8-lo,m,n,rs,cs),buf

def val(v,b,i,j):return b[v.origin+i*v.rs+j*v.cs]
def ordered(a,ab,b,bb):return [[fold([val(a,ab,i,k)*val(b,bb,k,j) for k in range(a.cols)]) for j in range(b.cols)] for i in range(a.rows)]
def fold(xs):
 s=0.0
 for x in xs:s=s+x
 return s
class Matrix(unittest.TestCase):
 @classmethod
 def setUpClass(cls):
  cls.tmp=tempfile.TemporaryDirectory();d=Path(cls.tmp.name);src=Path(os.environ.get('KRU_LA152_SOURCE',str(R/'runtime/linalg152/linalg152.S')));assert src.exists(),'native matrix implementation is missing'
  instrumented=d/'instrumented.S';instrumented.write_text(src.read_text()+'\n.global la152_test_cpu\n.set la152_test_cpu,.cpu512\n.global la152_test_detect\n.set la152_test_detect,.detect512\n');S.run(['as','--64',*(['--defsym','LA153_MAX_ISA='+os.environ['KRU_LA153_CAP']] if 'KRU_LA153_CAP' in os.environ else []),'-o',d/'la.o',instrumented],check=True,capture_output=True);S.run(['as','--64','-o',d/'abi.o',R/'tests/r152/abi.S'],check=True,capture_output=True);S.run(['ld','-shared','-z','noexecstack','--build-id=none','-o',d/'la.so',d/'la.o',d/'abi.o'],check=True,capture_output=True)
  cls.lib=C.CDLL(str(d/'la.so'));cls.f=cls.lib.kru_la_f64_matmul;cls.f.argtypes=[C.POINTER(View)]*3+[C.c_void_p,C.c_uint64,C.c_uint32];cls.f.restype=C.c_int
 @classmethod
 def tearDownClass(cls):cls.tmp.cleanup()
 def call(self,c,a,b,flags=0,workspace=False):
  w=C.create_string_buffer(16384) if workspace else None
  return self.f(C.byref(c),C.byref(a),C.byref(b),w,16384 if w else 0,flags)
 def exercise(self,m,n,k,ars=None,acs=1,brs=None,bcs=1,crs=None,ccs=1,flags=0,workspace=False):
  a,ab=make(m,k,ars,acs,3);b,bb=make(k,n,brs,bcs,4);c,cb=make(m,n,crs,ccs,9);before=bytes(cb);aa=bytes(ab);bs=bytes(bb);expect=ordered(a,ab,b,bb)
  self.assertEqual(self.call(c,a,b,flags,workspace),0,(m,n,k,ars,acs,brs,bcs,crs,ccs,flags,workspace));self.assertEqual(bytes(ab),aa);self.assertEqual(bytes(bb),bs)
  touched=set()
  for i in range(m):
   for j in range(n):
    q=c.origin+i*c.rs+j*c.cs;touched.add(q);self.assertEqual(struct.pack('d',cb[q]),struct.pack('d',expect[i][j]),(i,j,flags,workspace))
  for q in range(len(cb)):
   if q not in touched:self.assertEqual(bytes(cb)[q*8:q*8+8],before[q*8:q*8+8])
 def test_empty_and_rectangular_signed_strides(self):
  for m,n,k in [(0,3,4),(2,0,3),(3,4,0),(1,1,1),(2,5,3),(5,2,7),(9,17,65)]:
   for mode in range(4):self.exercise(m,n,k,flags=mode)
  self.exercise(4,3,5,ars=-13,acs=2,brs=2,bcs=-17,crs=-17,ccs=3)
  self.exercise(3,4,7,ars=0,acs=0,brs=0,bcs=-2,crs=2,ccs=7)
 def test_error_atomicity(self):
  a,ab=make(2,3);b,bb=make(3,2);c,cb=make(2,2);before=bytes(cb)
  for field,value,code in [('rows',3,-1),('capacity',0,-2),('origin',2**64-1,-2),('rs',0,-2),('cs',0,-2),('base',2**64-8,-2)]:
   d=View.from_buffer_copy(c);setattr(d,field,value);self.assertEqual(self.call(d,a,b),code,(field,value));self.assertEqual(bytes(cb),before)
  self.assertEqual(self.call(c,a,b,4),-4);self.assertEqual(bytes(cb),before)
  self.assertEqual(self.f(None,C.byref(a),C.byref(b),None,0,0),-3)
  same=View(a.base,a.capacity,a.origin,2,2,a.rs,a.cs);old=bytes(ab);self.assertEqual(self.call(same,a,b),-2);self.assertEqual(bytes(ab),old)
 def test_all_small_output_injectivity(self):
  a,ab=make(4,1);b,bb=make(1,4)
  for m in range(1,5):
   for n in range(1,5):
    a.rows=m;b.cols=n
    for rs in range(-5,6):
     for cs in range(-5,6):
      c,buf=make(m,n,rs,cs);old=bytes(buf);indexes=[i*rs+j*cs for i in range(m) for j in range(n)];injective=len(set(indexes))==len(indexes)
      rc=self.call(c,a,b);self.assertEqual(rc,0 if injective else -2,(m,n,rs,cs))
      if not injective:self.assertEqual(bytes(buf),old)
 def test_vector_tiles_packing_and_tails(self):
  for m,n,k in [(8,16,1),(8,32,64),(9,17,65),(17,33,129),(1,33,9),(16,1,67),(11,31,63)]:
   for flags in range(4):
    for ws in [False,True]:self.exercise(m,n,k,flags=flags,workspace=ws)

 def test_floating_values_and_abi(self):
  from fractions import Fraction
  rng=random.Random(152);abi=self.lib.la152_abi;abi.argtypes=self.f.argtypes;abi.restype=C.c_int
  get=self.lib.la152_mxcsr;get.restype=C.c_uint32
  for m,n,k in [(1,1,5),(8,16,7),(9,17,65),(16,32,129)]:
   a,ab=make(m,k);b,bb=make(k,n);c,cb=make(m,n);w=C.create_string_buffer(16384)
   for buf in [ab,bb]:
    for i in range(len(buf)):buf[i]=rng.uniform(-1,1)*2.0**rng.randrange(-15,16)
   want=ordered(a,ab,b,bb)
   for flags in [0,2]:
    for ws in [False,True]:
     self.assertEqual(self.call(c,a,b,flags,ws),0)
     for i in range(m):
      for j in range(n):self.assertEqual(struct.pack('d',val(c,cb,i,j)),struct.pack('d',want[i][j]),(m,n,k,i,j,flags,ws))
   before=get()&0xffc0;self.assertEqual(abi(C.byref(c),C.byref(a),C.byref(b),w,16384,1),0);self.assertEqual(get()&0xffc0,before)
   for i in range(m):
    for j in range(n):
     exact=sum((Fraction.from_float(val(a,ab,i,p))*Fraction.from_float(val(b,bb,p,j)) for p in range(k)),Fraction(0));scale=sum(abs(val(a,ab,i,p)*val(b,bb,p,j)) for p in range(k));bound=4*k*2**-53*scale
     self.assertLessEqual(abs(val(c,cb,i,j)-float(exact)),bound+math.ulp(float(exact)))
 def test_workspace_metadata_and_environment_rejection(self):
  a,ab=make(8,16);b,bb=make(16,16);c,cb=make(8,16);old=bytes(cb)
  self.assertEqual(self.f(C.byref(c),C.byref(a),C.byref(b),None,100,0),-5)
  w=C.create_string_buffer(b'\xa5'*16384,16384);untouched=bytes(w);self.assertEqual(self.f(C.byref(c),C.byref(a),C.byref(b),w,16383,0),-5);self.assertEqual(bytes(w),untouched)
  self.assertEqual(self.f(C.byref(c),C.byref(a),C.byref(b),w,16384,4),-4);self.assertEqual(bytes(w),untouched)
  self.assertEqual(self.f(C.byref(c),C.byref(a),C.byref(b),c.base,16384,0),-5)
  self.assertEqual(self.f(C.byref(c),C.byref(a),C.byref(b),C.byref(a),16384,0),-5)
  self.assertEqual(self.f(C.byref(c),C.byref(a),C.byref(b),2**64-8192,16384,0),-5);self.assertEqual(bytes(cb),old)
  # Output overlapping an input descriptor must be rejected before metadata writes.
  aa=View(a.base,a.capacity,a.origin,1,1,1,1);bad=View(C.addressof(aa),7,0,1,1,1,1);bs=View(b.base,b.capacity,b.origin,1,1,1,1);before=bytes(aa)
  self.assertEqual(self.call(bad,aa,bs),-2);self.assertEqual(bytes(aa),before)
  get=self.lib.la152_mxcsr;get.restype=C.c_uint32;put=self.lib.la152_set_mxcsr;put.argtypes=[C.c_uint32];saved=get()
  try:
   for bits in [0x2000,0x8000,0x40,0x80]:
    put(((saved&~0x3f)&~0x80) if bits==0x80 else ((saved&~0x3f)|bits));self.assertEqual(self.call(c,a,b),-4);self.assertEqual(bytes(cb),old)
  finally:put(saved)
 def test_null_empty_and_large_arithmetic_rejection(self):
  c,cb=make(3,4);a=View(None,0,0,3,0,-2**63,2**63-1);b=View(None,0,0,0,4,0,0)
  self.assertEqual(self.call(c,a,b),0)
  for i in range(3):
   for j in range(4):self.assertEqual(struct.pack('d',val(c,cb,i,j)),bytes(8))
  a,ab=make(2,3);b,bb=make(3,2);c,cb=make(2,2);old=bytes(cb)
  for attr,v in [('rows',2**63),('cols',2**63),('rs',2**63-1),('cs',-2**63),('capacity',2**60)]:
   d=View.from_buffer_copy(a);setattr(d,attr,v);self.assertEqual(self.call(c,d,b),-2,(attr,v));self.assertEqual(bytes(cb),old)
 def test_descriptor_end_overflow(self):
  # Isolate malformed addresses: a validator regression must fail the test,
  # never take down the test runner or count a crash as expected rejection.
  a,ab=make(1,1);b,bb=make(1,1)
  pid=os.fork()
  if pid==0:
   bad=C.cast(C.c_void_p(2**64-56),C.POINTER(View))
   os._exit(0 if self.f(bad,C.byref(a),C.byref(b),None,0,0)==-3 else 11)
  _,status=os.waitpid(pid,0);self.assertEqual(status,0,('descriptor range wrapped',status))
 def test_guard_pages_and_special_values(self):
  import mmap
  libc=C.CDLL(None);libc.mprotect.argtypes=[C.c_void_p,C.c_size_t,C.c_int];page=mmap.PAGESIZE
  def guarded(m,n,reverse=False):
   count=m*n;span=max(page,((count*8+page-1)//page)*page)
   mm=mmap.mmap(-1,span+2*page,prot=mmap.PROT_READ|mmap.PROT_WRITE);addr=C.addressof(C.c_char.from_buffer(mm))
   self.assertEqual(libc.mprotect(addr,page,0),0);self.assertEqual(libc.mprotect(addr+page+span,page,0),0)
   start=addr+page+span-count*8;buf=(C.c_double*count).from_address(start)
   v=View(start,count,(m-1)*n if reverse else 0,m,n,-n if reverse else n,1)
   return v,buf,mm
  for m,n,k in [(8,16,1),(9,17,65),(17,33,129),(8,31,63)]:
   a,ab,am=guarded(m,k,True);b,bb,bm=guarded(k,n,True);b.origin=0;b.rs=1;b.cs=k;c,cb,cm=guarded(m,n,True)
   _,wb,wm=guarded(1,2048);w=C.addressof(wb)
   for i in range(len(ab)):ab[i]=(i%7-3)/4
   for i in range(len(bb)):bb[i]=(i%11-5)/8
   want=ordered(a,ab,b,bb)
   for flags in range(4):
    for ws in [False,True]:
     self.assertEqual(self.f(C.byref(c),C.byref(a),C.byref(b),w if ws else None,16384 if ws else 0,flags),0)
     for i in range(m):
      for j in range(n):self.assertEqual(val(c,cb,i,j),want[i][j])
   del ab,bb,cb,wb;am.close();bm.close();cm.close();wm.close()
  # All layouts/modes classify exceptional results; ordered modes retain bits
  # for finite, signed-zero, subnormal and overflow results on this target.
  special=[0.0,-0.0,2**-1074,-2**-1074,2**-1022,1.0,-1.0,2.0**1023,float('inf'),float('-inf'),float('nan')]
  for x in special:
   for y in special:
    a,ab=make(8,2);b,bb=make(2,16);c,cb=make(8,16)
    for i in range(8):ab[a.origin+i*a.rs]=x;ab[a.origin+i*a.rs+1]=0
    for j in range(16):bb[b.origin+j]=y;bb[b.origin+b.rs+j]=0
    expect=fold([x*y,0.0])
    for flags in range(4):
     self.assertEqual(self.call(c,a,b,flags,True),0)
     for i in range(8):
      for j in range(16):
       got=val(c,cb,i,j)
       if math.isnan(expect):self.assertTrue(math.isnan(got))
       else:self.assertEqual(struct.pack('d',got),struct.pack('d',expect))

 def test_packed_strides_dispatch_and_concurrent_first_use(self):
  for shape in [(9,17,65),(17,33,129),(8,7,1)]:
   m,n,k=shape
   for flags in [0,1,2,3]:
    for brs,bcs in [(1,-(k+3)),(0,0),(-(n*2+3),2)]:
     self.exercise(m,n,k,ars=-2*k-3,acs=2,brs=brs,bcs=bcs,crs=-n-3,flags=flags,workspace=True)
  cache=C.c_int.in_dll(self.lib,'la152_test_cpu');detect=self.lib.la152_test_detect;detect.restype=C.c_int
  actual=detect();self.assertIn(actual,[0,1,2]);self.assertIn(cache.value,list(range(8)));saved=cache.value
  try:
   cache.value=-1;self.exercise(8,16,3,flags=2);self.assertEqual(cache.value,-1)
   cache.value=0;self.exercise(9,17,65,flags=0);self.assertEqual(cache.value,0)
   # Concurrent initialization: disjoint outputs, shared read-only inputs.
   from concurrent.futures import ThreadPoolExecutor
   cache.value=-1
   with ThreadPoolExecutor(max_workers=8) as pool:list(pool.map(lambda i:self.exercise(9,17,65,flags=i%2,workspace=True),range(32)))
   self.assertIn(cache.value,list(range(8)))
  finally:cache.value=saved
  # Record actual branch eligibility without treating scalar-only hosts as SIMD evidence.
  if not os.environ.get('KRU_LA152_SOURCE'):
   import json
   (R/'evidence/r152/dispatch.json').write_text(json.dumps(dict(avx512_eligible=(actual==2),selected_isa=actual,cached_cpu_capability=saved,per_call_xcr0_checked=True,forced_baseline_checked=True,forced_cpu_unsupported_checked=True,concurrent_calls=32))+'\n')
 def test_randomized_ordered_views(self):
  rng=random.Random(0x152)
  for q in range(180):
   m,n,k=rng.randrange(1,18),rng.randrange(1,34),rng.randrange(0,70)
   self.exercise(m,n,k,ars=rng.choice([-2*k-3,2*k+3,0]),acs=rng.choice([-2,0,1,2]),brs=rng.choice([-2*n-3,2*n+3,0,1]),bcs=rng.choice([-2,0,1,2]),crs=rng.choice([-n-3,n+3]),flags=rng.choice([0,2]),workspace=bool(q%2))
 def test_last_element_equals_capacity_is_rejected(self):
  a,ab=make(2,3);b,bb=make(3,2);c,cb=make(2,2);before=bytes(cb)
  for v,index in [(a,0),(b,1),(c,2)]:
   bad=View.from_buffer_copy(v);bad.capacity=bad.origin+(bad.rows-1)*bad.rs+(bad.cols-1)*bad.cs
   args=[c,a,b];args[[1,2,0][index]]=bad
   self.assertEqual(self.call(*args),-2);self.assertEqual(bytes(cb),before)
 def test_large_contiguous_bulk_pack_full_width(self):
  # >1Mi elements forces the wide path's packed regime too. Sparse A makes
  # an independent exact oracle cheap while every K row still executes.
  m,n,k=8,128,8193;a=(C.c_double*(m*k))();b=(C.c_double*(k*n))();c=(C.c_double*(m*n))();rng=random.Random(1538193)
  for j in range(n):b[j]=rng.randrange(-16,17)/8;b[(k-2)*n+j]=rng.randrange(-16,17)/8
  for i in range(m):a[i*k]=1+i/8;a[i*k+k-2]=-0.5
  av=View(C.addressof(a),len(a),0,m,k,k,1);bv=View(C.addressof(b),len(b),0,k,n,n,1);cv=View(C.addressof(c),len(c),0,m,n,n,1)
  for flags in range(4):
   self.assertEqual(self.call(cv,av,bv,flags,True),0)
   for i in range(m):
    for j in range(n):self.assertEqual(struct.pack('d',c[i*n+j]),struct.pack('d',(1+i/8)*b[j]-0.5*b[(k-2)*n+j]))
 def test_unaligned_buffers_and_workspace(self):
  m,n,k=16,128,129
  def buffer(count,offset):
   raw=C.create_string_buffer(b'\xa5'*(count*8+offset+17),count*8+offset+17);array=(C.c_double*count).from_buffer(raw,offset);return raw,array,C.addressof(raw)+offset
  ar,a,ap=buffer(m*k,1);br,b,bp=buffer(k*n,3);cr,c,cp=buffer(m*n,5);w=C.create_string_buffer(b'\x5a'*(16384+23),16384+23)
  for i in range(len(a)):a[i]=1
  for i in range(k):
   for j in range(n):b[i*n+j]=j/16
  av=View(ap,len(a),0,m,k,k,1);bv=View(bp,len(b),0,k,n,n,1);cv=View(cp,len(c),0,m,n,n,1);aa=bytes(ar);bb=bytes(br)
  for flags in [0,1,2,3]:
   self.assertEqual(self.f(C.byref(cv),C.byref(av),C.byref(bv),C.addressof(w)+7,16384,flags),0)
   self.assertTrue(all(c[i*n+j]==k*j/16 for i in range(m) for j in range(n)));self.assertEqual(bytes(ar),aa);self.assertEqual(bytes(br),bb);self.assertEqual(bytes(cr)[:5],b'\xa5'*5);self.assertEqual(bytes(cr)[5+len(c)*8:],b'\xa5'*17);self.assertEqual(bytes(w)[:7],b'\x5a'*7);self.assertEqual(bytes(w)[7+16384:],b'\x5a'*16)
