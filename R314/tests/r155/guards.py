"""Page boundaries and independently sentinel-checked SysV public call frames."""
import ctypes as C,mmap,subprocess as S,tempfile,random,json
from pathlib import Path
R=Path(__file__).resolve().parents[2];U=C.c_uint64;P=C.POINTER(U);Z=C.c_size_t;pg=mmap.PAGESIZE;lc=C.CDLL(None);lc.mprotect.argtypes=[C.c_void_p,Z,C.c_int];g=random.Random(155);count=0

def guarded(n,end):
 sz=(n*8+pg-1)//pg*pg;m=mmap.mmap(-1,sz+2*pg,prot=3);a=C.addressof(C.c_char.from_buffer(m));assert lc.mprotect(a,pg,0)==lc.mprotect(a+pg+sz,pg,0)==0
 return m,C.cast(a+pg+(sz-n*8 if end else 0),P)
def close(m):assert lc.mprotect(C.addressof(C.c_char.from_buffer(m)),len(m),3)==0;m.close()
with tempfile.TemporaryDirectory() as td:
 d=Path(td);base=(R/'tests/r146/abi.S').read_text();src=d/'abi.S';src.write_text(base.replace('test_speed146_abi','test_div155_abi').replace('sub rsp,24','sub rsp,40').replace('add rsp,24','add rsp,40').replace('mov rax,[rsp+80]\n mov [rsp],rax\n mov rax,[rsp+88]\n mov [rsp+8],rax','mov rax,[rsp+96]\n mov [rsp],rax\n mov rax,[rsp+104]\n mov [rsp+8],rax\n mov rax,[rsp+112]\n mov [rsp+16],rax\n mov rax,[rsp+120]\n mov [rsp+24],rax').replace('call kru_mp52_mul_speed','call kru_big53_udivrem_compact'));S.run(['as','--64','-o',d/'abi.o',src],check=True);obj=d/'pinned.o';S.run([R/'kru','bigint53-object',obj],check=True,capture_output=True);S.run(['ld','-shared','-o',d/'a.so',obj,d/'abi.o'],check=True);l=C.CDLL(str(d/'a.so'));f=l.test_div155_abi;f.argtypes=[P,Z,P,Z,P,Z,P,Z,P,Z];f.restype=C.c_int;query=l.kru_big53_fast_div_scratch_limbs;query.argtypes=[Z,Z];query.restype=Z
 for an,bn in [(8,1),(17,1),(31,1),(32,1),(33,1),(129,1),(1025,2),(81,32),(261,129),(1029,257),(4099,1025)]:
  for sh in ([0,1,31,62] if bn==1 else [0,1,31,63]):
   for end in [False,True]:
    for need in sorted(set([an+bn+1,max(an+bn+1,query(an,bn))])):
     qn=an-bn+1;pairs=[guarded(n,end) for n in [an,bn,qn,bn,need]];a,b,q,r,w=[p for m,p in pairs]
     for i in range(an):a[i]=g.getrandbits(64)
     for i in range(bn):b[i]=g.getrandbits(64)
     b[bn-1]=(b[bn-1]>>sh)|(1<<(63-sh));av=int.from_bytes(C.string_at(a,an*8),'little');bv=int.from_bytes(C.string_at(b,bn*8),'little');before=C.string_at(a,an*8),C.string_at(b,bn*8);C.memset(w,0xa5,need*8)
     assert f(a,an,b,bn,q,qn,r,bn,w,need)==0,(an,bn,sh,end,need)
     assert (int.from_bytes(C.string_at(q,qn*8),'little'),int.from_bytes(C.string_at(r,bn*8),'little'))==divmod(av,bv);assert(C.string_at(a,an*8),C.string_at(b,bn*8))==before;count+=1
     for m,p in pairs:close(m)
print(json.dumps(dict(guarded_divisions=count,scope='Protected pages before/after actual buffers, all outputs exact Python divmod, callee saves/DF/stack arguments checked by independent wrapper.')))
