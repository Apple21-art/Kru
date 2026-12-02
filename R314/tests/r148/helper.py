"""Test the pinned object's actual hidden helper through a separate ABI wrapper."""
from pathlib import Path
import ctypes as C,random,tempfile,subprocess as S,json,hashlib
R=Path(__file__).resolve().parents[2];U=C.c_uint64;P=C.POINTER(U);rng=random.Random(148);count=borrow=0
with tempfile.TemporaryDirectory() as td:
 d=Path(td);s=d/'wrapper.S';s.write_text('.text\n.globl observe148\n.type observe148,@function\nobserve148: jmp kru_submul148\n.section .note.GNU-stack,"",@progbits\n');o=d/'wrapper.o';so=d/'observer.so';S.run(['as','--64','-o',o,s],check=True);S.run(['ld','-shared','-o',so,o,R/'build/r148/bigint53-pinned.o'],check=True);l=C.CDLL(str(so));f=l.observe148;f.argtypes=[P,P,C.c_size_t,U];f.restype=C.c_int
 assert f(None,None,0,0)==0
 for i in range(10400):
  n=([1,2,3,4,7,8,15,16,17,31,32,33,63,64,65,127,128,129,257,1024,4097][i%21] if i<400 else rng.randrange(1,258));B=1<<(64*n);M=B<<64
  q=[0,1,(1<<64)-1,rng.getrandbits(64)][i%4];v=B-1 if i%7==0 else rng.getrandbits(64*n);x=[0,M-1,rng.getrandbits(64*(n+1))][i%3]
  a=(U*(n+3))();a[0]=a[-1]=0x148;ap=C.cast(C.byref(a,8),P);C.memmove(ap,x.to_bytes((n+1)*8,'little'),(n+1)*8);b=(U*n).from_buffer_copy(v.to_bytes(n*8,'little'));before=bytes(b)
  rc=f(ap,b,n,q);expected=x-q*v
  assert rc==int(expected<0) and int.from_bytes(C.string_at(ap,(n+1)*8),'little')==expected%M,(i,n)
  assert a[0]==a[-1]==0x148 and bytes(b)==before;count+=1;borrow+=rc
print(json.dumps(dict(cases=count,outgoing_borrows=borrow,object_sha256=hashlib.sha256((R/'build/r148/bigint53-pinned.o').read_bytes()).hexdigest(),scope='independent Python exact integers; pinned helper, canaries and divisor preserved')))
