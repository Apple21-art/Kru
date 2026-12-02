"""Independent exact oracle for the ADX kernel and public hidden dispatcher."""
from pathlib import Path
import ctypes as C, hashlib, json, os, random, subprocess as S, tempfile
R=Path(__file__).resolve().parents[2]; U=C.c_uint64; P=C.POINTER(U)
ADX=all(x in Path('/proc/cpuinfo').read_text().split() for x in ['adx','bmi2'])
def run(obj=None):
 with tempfile.TemporaryDirectory() as td:
  d=Path(td)
  if obj is None:
   obj=d/'kernel.o'
   S.run(['as','--64','-o',obj,Path(os.environ.get('KRU157_ASM_SOURCE',R/'runtime/bigint53/submul157.S'))],check=True)
   if not ADX:
    print(json.dumps({'status':'SKIP','reason':'raw optional kernel requires native BMI2+ADX'}));return
   names=['kru_submul157_adx']
  else: names=['kru_submul148','kru_submul148_baseline']+(['kru_submul157_adx'] if ADX else [])
  wrap=d/'wrapper.S'; wrap.write_text('.text\n'+''.join(f'.globl observe{i}\nobserve{i}: jmp {n}\n' for i,n in enumerate(names))+'.section .note.GNU-stack,"",@progbits\n')
  S.run(['as','--64','-o',d/'w.o',wrap],check=True)
  S.run(['ld','-shared','-z','noexecstack','-o',d/'test.so',d/'w.o',obj],check=True)
  lib=C.CDLL(str(d/'test.so')); counts={}
  for j,name in enumerate(names):
   f=getattr(lib,f'observe{j}'); f.argtypes=[P,P,C.c_size_t,U]; f.restype=C.c_int
   assert f(None,None,0,0)==0
   rng=random.Random(157); borrows=0
   for i in range(4096):
    sizes=[1,2,3,4,7,8,15,16,17,31,32,33,63,64,65,127,128,129,257,1024,4097]
    n=sizes[i%len(sizes)] if i<210 else rng.randrange(1,259)
    B=1<<(64*n); M=B<<64; q=[0,1,(1<<64)-1,rng.getrandbits(64)][i%4]
    v=[B-1,1,0,rng.getrandbits(64*n)][(i//4)%4]
    x=[0,M-1,rng.getrandbits(64*(n+1))][i%3]
    a=(U*(n+3))(); a[0]=a[-1]=0x157; ap=C.cast(C.byref(a,8),P)
    C.memmove(ap,x.to_bytes((n+1)*8,'little'),(n+1)*8)
    b=(U*n).from_buffer_copy(v.to_bytes(n*8,'little')); before=bytes(b)
    rc=f(ap,b,n,q); expected=x-q*v
    assert rc==int(expected<0) and int.from_bytes(C.string_at(ap,(n+1)*8),'little')==expected%M,(name,i,n)
    assert a[0]==a[-1]==0x157 and bytes(b)==before,(name,i,'canary')
    borrows+=rc
   counts[name]={'cases':4096,'outgoing_borrows':borrows}
  print(json.dumps({'counts':counts,'object_sha256':hashlib.sha256(Path(obj).read_bytes()).hexdigest(),'scope':'Python exact integers; all output limbs, borrow, canaries, unchanged divisor'}))
if __name__=='__main__': run(Path(os.environ['KRU157_OBJECT']) if os.environ.get('KRU157_OBJECT') else None)
