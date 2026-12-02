"""Published Algorithm4 model plus independent exact native quotient/remainder."""
from pathlib import Path
import ctypes as C,subprocess as S,tempfile,unittest,random,os
R=Path(__file__).resolve().parents[2]
SRC=Path(os.environ.get('KRU_DIV155_SRC',R/'runtime/bigint53/div155.S'))
class QR(C.Structure):_fields_=[('q',C.c_uint64),('r',C.c_uint64)]
ABI=r"""
.text
.global observe_word_abi155
.type observe_word_abi155,@function
observe_word_abi155:
 push rbx
 push rbp
 push r12
 push r13
 push r14
 push r15
 sub rsp,8
 movabs rbx,0x155123456789abcd
 mov rbp,rbx
 mov r12,rbx
 mov r13,rbx
 mov r14,rbx
 mov r15,rbx
 call kru_divword155
 mov r10,rax
 movabs r11,0x155123456789abcd
 cmp rbx,r11
 jne .Labi_bad155
 cmp rbp,r11
 jne .Labi_bad155
 cmp r12,r11
 jne .Labi_bad155
 cmp r13,r11
 jne .Labi_bad155
 cmp r14,r11
 jne .Labi_bad155
 cmp r15,r11
 jne .Labi_bad155
 pushfq
 pop rax
 test eax,1024
 jnz .Labi_bad155
 xor eax,eax
 jmp .Labi_end155
.Labi_bad155:
 mov eax,99
.Labi_end155:
 mov rdx,r10
 add rsp,8
 pop r15
 pop r14
 pop r13
 pop r12
 pop rbp
 pop rbx
 ret
.size observe_word_abi155,.-observe_word_abi155
"""
class Inverse(unittest.TestCase):
 def test_native_step(self):
  src=SRC;self.assertTrue(src.exists(),'normalized reciprocal helper missing')
  with tempfile.TemporaryDirectory() as td:
   d=Path(td);s=src.read_text()+'\n.text\n.global observe155\nobserve155: jmp kru_divstep155\n'
   (d/'a.S').write_text(s);S.run(['as','--64','-o',d/'a.o',d/'a.S'],check=True,capture_output=True);S.run(['ld','-shared','-z','noexecstack','-o',d/'a.so',d/'a.o'],check=True,capture_output=True);f=C.CDLL(str(d/'a.so')).observe155;f.argtypes=[C.c_uint64]*4;f.restype=QR;B=1<<64;g=random.Random(155)
   for i in range(60000):
    div=[B//2,B//2+1,B-1,B-2,(1<<63)|(1<<32),g.randrange(B//2,B)][i%6];h=[0,1,div-1,g.randrange(div)][i%4];lo=[0,1,B-1,g.getrandbits(64)][i//4%4];inv=(B*B-1)//div-B;got=f(h,lo,div,inv);want=divmod(h*B+lo,div);self.assertEqual((got.q,got.r),want,(h,lo,div,inv))
 def test_native_word_stream(self):
  self.assertIn('.global kru_divword155',(SRC).read_text())
  with tempfile.TemporaryDirectory() as td:
   d=Path(td);src=d/'a.S';src.write_text((SRC).read_text()+'\n.text\n.global observe_word155\nobserve_word155: jmp kru_divword155\n'+ABI);S.run(['as','--64','-o',d/'a.o',src],check=True);S.run(['ld','-shared','-o',d/'a.so',d/'a.o'],check=True);lib=C.CDLL(str(d/'a.so'));f=lib.observe_word155;f.argtypes=[C.POINTER(C.c_uint64),C.c_size_t,C.POINTER(C.c_uint64),C.c_uint64,C.c_uint64,C.c_uint64];f.restype=C.c_uint64;abi=lib.observe_word_abi155;abi.argtypes=f.argtypes;abi.restype=QR;g=random.Random(1551);B=1<<64
   for sh in range(64):
    for n in [1,2,3,7,8,17,129,257]:
     den=g.randrange(1<<(63-sh),1<<(64-sh));a=g.getrandbits(64*n);aa=(C.c_uint64*n).from_buffer_copy(a.to_bytes(n*8,'little'));qq=(C.c_uint64*(n+2))(*[0x155]*(n+2));qp=C.cast(C.byref(qq,8),C.POINTER(C.c_uint64));D=den<<sh;rem=f(aa,n,qp,D,(B*B-1)//D-B,sh);self.assertEqual((int.from_bytes(C.string_at(qp,n*8),'little'),rem),divmod(a,den));self.assertEqual((qq[0],qq[-1]),(0x155,0x155));checked=abi(aa,n,qp,D,(B*B-1)//D-B,sh);self.assertEqual((checked.q,checked.r),(0,rem),'callee saves or DF')
 def test_exhaustive_8bit_model(self):
  B=256;mask=B-1;count=0
  for d in range(B//2,B):
   v=(B*B-1)//d-B
   for h in range(d):
    for lo in range(B):
     t=v*h+h*B+lo;frac=t&mask;q=((t>>8)+1)&mask;r=(lo-q*d)&mask
     if r>frac:q=(q-1)&mask;r=(r+d)&mask
     if r>=d:q=(q+1)&mask;r-=d
     self.assertEqual((q,r),divmod(h*B+lo,d));count+=1
  self.assertEqual(count,6275072)
if __name__=='__main__':unittest.main()
