"""Native stack limit and independent compression semantics, development only."""
from pathlib import Path
import unittest,tempfile,subprocess as S,os,resource
R=Path(__file__).resolve().parents[2]

def build_stack(source,folder,budget):
 S.run(['as','--64','-o',folder/'sha.o',source],check=True,capture_output=True)
 S.run(['as','--64','-I',R,'--defsym',f'STACK_BUDGET={budget}','-o',folder/'stack.o',R/'tests/r151/stack.S'],check=True,capture_output=True)
 S.run(['ld','-z','noexecstack','-o',folder/'stack',folder/'stack.o',folder/'sha.o'],check=True,capture_output=True)
 return folder/'stack'

def no_core():resource.setrlimit(resource.RLIMIT_CORE,(0,0))
class SHAStack(unittest.TestCase):
 def test_sha_fits_256_byte_guarded_stack(self):
  with tempfile.TemporaryDirectory() as td:
   p=build_stack(R/'compiler/native_driver/sha256.S',Path(td),256)
   v=S.run([p],capture_output=True,preexec_fn=no_core,timeout=3)
   self.assertEqual(v.returncode,0,('SHA exceeded real guarded256-byte budget or digest failed',v.returncode,v.stderr))
 def test_old_kernel_is_detected_by_guard(self):
  with tempfile.TemporaryDirectory() as td:
   p=build_stack(R/'tests/r151/sha150.S',Path(td),256)
   v=S.run([p],capture_output=True,preexec_fn=no_core,timeout=3)
   self.assertEqual(v.returncode,-11)
   p=build_stack(R/'tests/r151/sha150.S',Path(td),512)
   self.assertEqual(S.run([p],capture_output=True,preexec_fn=no_core,timeout=3).returncode,0)

class Compression(unittest.TestCase):
 def test_arbitrary_chaining_states(self):
  import ctypes as C,random,struct,re,sys
  sys.path.insert(0,str(R))
  from tests.r81.sha256_oracle import build
  source=(R/'tests/r151/sha150.S').read_text().split('.Lsha256_k:')[1]
  K=[int(s,16) for s in re.findall(r'0x[0-9a-f]{8}',source)];self.assertEqual(len(K),64)
  mask=(1<<32)-1
  def rr(x,n):return ((x>>n)|(x<<(32-n)))&mask
  def reference(h,block):
   w=list(struct.unpack('>16I',block))
   for t in range(16,64):w.append(((rr(w[t-2],17)^rr(w[t-2],19)^(w[t-2]>>10))+w[t-7]+(rr(w[t-15],7)^rr(w[t-15],18)^(w[t-15]>>3))+w[t-16])&mask)
   a,b,c,d,e,f,g,z=h
   for t in range(64):
    t1=(z+(rr(e,6)^rr(e,11)^rr(e,25))+((e&f)^((~e)&g))+K[t]+w[t])&mask;t2=((rr(a,2)^rr(a,13)^rr(a,22))+((a&b)^(a&c)^(b&c)))&mask
    a,b,c,d,e,f,g,z=(t1+t2)&mask,a,b,c,(d+t1)&mask,e,f,g
   return [(x+y)&mask for x,y in zip(h,[a,b,c,d,e,f,g,z])]
  with tempfile.TemporaryDirectory() as td:
   lib=build(R/'compiler/native_driver/sha256.S',Path(td));rng=random.Random(151)
   for i in range(256):
    state=[rng.getrandbits(32) for _ in range(8)];raw=C.create_string_buffer(112);struct.pack_into('<8IQQ',raw,0,*state,0,0)
    data=rng.randbytes(64*(1+i%5));want=state
    for p in range(0,len(data),64):want=reference(want,data[p:p+64])
    buf=C.create_string_buffer(data);self.assertEqual(lib.kru_sha256_update(raw,buf,len(data)),1);self.assertEqual(list(struct.unpack_from('<8I',raw)),want,i)
