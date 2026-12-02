"""Guard pages plus independently sentinel-checked callee saves/DF/stack args."""
import ctypes as C,mmap,subprocess as S,tempfile,random,json
from pathlib import Path
R=Path(__file__).resolve().parents[2];U=C.c_uint64;P=C.POINTER(U);Z=C.c_size_t;pg=mmap.PAGESIZE;lc=C.CDLL(None);lc.mprotect.argtypes=[C.c_void_p,Z,C.c_int];rng=random.Random(148)
def guarded(n,end):
 sz=(n*8+pg-1)//pg*pg;m=mmap.mmap(-1,sz+2*pg,prot=3);a=C.addressof(C.c_char.from_buffer(m));assert lc.mprotect(a,pg,0)==lc.mprotect(a+pg+sz,pg,0)==0
 return m,C.cast(a+pg+(sz-n*8 if end else 0),P)
def close(m):assert lc.mprotect(C.addressof(C.c_char.from_buffer(m)),len(m),3)==0;m.close()
products=divisions=errors=0
with tempfile.TemporaryDirectory() as td:
 d=Path(td);base=(R/'tests/r146/abi.S').read_text();div=base.replace('test_speed146_abi','test_div148_abi').replace('sub rsp,24','sub rsp,40').replace('add rsp,24','add rsp,40').replace('mov rax,[rsp+80]\n mov [rsp],rax\n mov rax,[rsp+88]\n mov [rsp+8],rax','mov rax,[rsp+96]\n mov [rsp],rax\n mov rax,[rsp+104]\n mov [rsp+8],rax\n mov rax,[rsp+112]\n mov [rsp+16],rax\n mov rax,[rsp+120]\n mov [rsp+24],rax').replace('call kru_mp52_mul_speed','call kru_big53_udivrem_compact')
 for family in ['math52','bigint53']:
  src=d/'abi.S';src.write_text(base+base.replace('test_speed146_abi','test_low148_abi').replace('call kru_mp52_mul_speed','call kru_mp52_mul_lowmem')+(div if family=='bigint53' else ''));abi=d/'abi.o';S.run(['as','--64','-o',abi,src],check=True);so=d/(family+'.so');S.run(['ld','-shared','-o',so,R/'build/r148'/(family+'-pinned.o'),abi],check=True);l=C.CDLL(str(so))
  for profile,wrapper in [('speed','test_speed146_abi'),('lowmem','test_low148_abi')]:
   f=getattr(l,wrapper);f.argtypes=[P,Z,P,Z,P,Z,P,Z];f.restype=C.c_int;q=getattr(l,'kru_mp52_'+profile+'_scratch_limbs');q.argtypes=[Z,Z];q.restype=Z
   for an,bn in [(66,65),(513,512),(129,64),(197,65),(4099,129),(8193,513),(1027,1025)]:
    for end in [False,True]:
     need=q(an,bn);sizes=[an,bn,an+bn+2,max(1,need)];pairs=[guarded(n,end) for n in sizes];a,b,o,w=[p for m,p in pairs]
     for p,n in zip([a,b,o,w],sizes):C.memset(p,0xa5,n*8)
     for i in range(an):a[i]=rng.getrandbits(64)
     for i in range(bn):b[i]=rng.getrandbits(64)
     av=int.from_bytes(C.string_at(a,an*8),'little');bv=int.from_bytes(C.string_at(b,bn*8),'little');assert f(a,an,b,bn,o,an+bn+2,w,need)==0
     assert int.from_bytes(C.string_at(o,(an+bn)*8),'little')==av*bv and o[an+bn]==o[an+bn+1]==0xa5a5a5a5a5a5a5a5;products+=1
     bad=[(a,an,b,bn,o,an+bn-1,w,need,-4),(a,an,b,bn,a,an+bn,w,need,-2)]
     if need:bad +=[(a,an,b,bn,o,an+bn,w,need-1,-4),(a,an,b,bn,o,an+bn,a,need,-2),(a,an,b,bn,o,an+bn+2,C.cast(C.byref(o.contents,(an+bn)*8),P),need,-2)]
     for v in bad:
      snapshots=[C.string_at(p,n*8) for (m,p),n in zip(pairs,sizes)];assert f(*v[:-1])==v[-1] and [C.string_at(p,n*8) for (m,p),n in zip(pairs,sizes)]==snapshots;errors+=1
     for m,p in pairs:close(m)
  if family=='bigint53':
   f=l.test_div148_abi;f.argtypes=[P,Z,P,Z,P,Z,P,Z,P,Z];f.restype=C.c_int;q=l.kru_big53_fast_div_scratch_limbs;q.argtypes=[Z,Z];q.restype=Z
   for an,bn in [(197,65),(1029,257),(4099,1025),(4098,4097)]:
    for end in [False,True]:
     for need in sorted(set([an+bn+1,max(an+bn+1,q(an,bn))])):
      qn=an-bn+1;pairs=[guarded(n,end) for n in [an,bn,qn,bn,need]];a,b,o,r,w=[p for m,p in pairs]
      for i in range(an):a[i]=rng.getrandbits(64)
      for i in range(bn):b[i]=rng.getrandbits(64)
      b[bn-1]|=1<<63;av=int.from_bytes(C.string_at(a,an*8),'little');bv=int.from_bytes(C.string_at(b,bn*8),'little');assert f(a,an,b,bn,o,qn,r,bn,w,need)==0
      assert (int.from_bytes(C.string_at(o,qn*8),'little'),int.from_bytes(C.string_at(r,bn*8),'little'))==divmod(av,bv);divisions+=1
      for m,p in pairs:close(m)
print(json.dumps(dict(guarded_products=products,guarded_divisions=divisions,atomic_errors=errors,abi='callee saves, stack arguments and DF checked')))
