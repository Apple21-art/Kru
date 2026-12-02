from pathlib import Path
import ctypes as C,mmap,resource,subprocess as S,tempfile,os
from tests.r152.test_matrix import View
R=Path(__file__).resolve().parents[2];resource.setrlimit(resource.RLIMIT_CORE,(0,0));lc=C.CDLL(None);lc.mprotect.argtypes=[C.c_void_p,C.c_size_t,C.c_int]
class Guard:
 def __init__(self,m,n,rs,cs=1):
  lo=min(0,(m-1)*rs)+min(0,(n-1)*cs);hi=max(0,(m-1)*rs)+max(0,(n-1)*cs);z=hi-lo+1;pages=(z*8+4095)//4096;self.mem=mmap.mmap(-1,(pages+2)*4096);self.anchor=(C.c_char*len(self.mem)).from_buffer(self.mem);p=C.addressof(self.anchor);assert lc.mprotect(p,4096,0)==0 and lc.mprotect(p+(pages+1)*4096,4096,0)==0;start=p+4096 if rs<0 or cs<0 else p+(pages+1)*4096-z*8;self.buf=(C.c_double*z).from_address(start);self.v=View(C.addressof(self.buf),z,-lo,m,n,rs,cs)
  for q in range(z):self.buf[q]=-37
 def fill(self,x):
  v=self.v
  for i in range(v.rows):
   for j in range(v.cols):self.buf[v.origin+i*v.rs+j*v.cs]=x
with tempfile.TemporaryDirectory() as td:
 d=Path(td);src=Path(os.environ.get('KRU_LA152_SOURCE',str(R/'runtime/linalg152/linalg152.S')));S.run(['as','--64','-o',d/'la.o',src],check=True,capture_output=True);S.run(['ld','-shared','-z','noexecstack','-o',d/'la.so',d/'la.o'],check=True,capture_output=True);lib=C.CDLL(str(d/'la.so'));f=lib.kru_la_f64_matmul;f.argtypes=[C.POINTER(View)]*3+[C.c_void_p,C.c_size_t,C.c_uint];count=0
 for m in (1,2,3,4,5,7,8,9,15,16,17):
  for n in (2,7,8,9,15,16,17,31,33):
   for sign in (-1,1):
    k=65;a=Guard(m,k,sign*(k+3));b=Guard(k,n,n+1);c=Guard(m,n,sign*(n+2));a.fill(1);b.fill(1)
    for f_ in (0,1):
     assert f(C.byref(c.v),C.byref(a.v),C.byref(b.v),None,0,f_)==0;assert all(c.buf[c.v.origin+i*c.v.rs+j]==k for i in range(m) for j in range(n));count+=1
 for m in (1,2,3,4,5,7,8,9):
  k,n=129,35;a=Guard(m,k,k+1);b=Guard(k,n,2*n+3,-2);c=Guard(m,n,n+1);a.fill(1);b.fill(1);w=C.create_string_buffer(16384)
  for f_ in (0,1):
   assert f(C.byref(c.v),C.byref(a.v),C.byref(b.v),w,16384,f_)==0;assert all(c.buf[c.v.origin+i*c.v.rs+j]==k for i in range(m) for j in range(n));count+=1
 print('Guarded products PASS',count)
