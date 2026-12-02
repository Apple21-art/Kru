#!/usr/bin/env python3
"""Pinned public API: exact guard pages, invalid spans, ABI, fallback."""
import ctypes as C,mmap,subprocess as S,tempfile,json,random,sys
from pathlib import Path
R=Path(__file__).resolve().parents[2];U=C.c_uint64;P=C.POINTER(U);Z=C.c_size_t;page=mmap.PAGESIZE
lc=C.CDLL(None);lc.mprotect.argtypes=[C.c_void_p,Z,C.c_int]
def guarded(n,end):
 payload=(n*8+page-1)//page*page;m=mmap.mmap(-1,payload+2*page,prot=3);a=C.addressof(C.c_char.from_buffer(m))
 assert lc.mprotect(a,page,0)==0 and lc.mprotect(a+page+payload,page,0)==0
 return m,C.cast(a+page+(payload-n*8 if end else 0),P)
count=errors=0;rng=random.Random(146)
with tempfile.TemporaryDirectory() as td:
 d=Path(td);abi=d/'abi.o';src=d/'low.S';src.write_text((R/'tests/r146/abi.S').read_text().replace('call kru_mp52_mul_speed','call kru_mp52_mul_lowmem'));S.run(['as','--64','-o',abi,src],check=True)
 for family in ['math52','bigint53']:
  obj=d/(family+'.o');so=obj.with_suffix('.so')
  if len(sys.argv)>1:obj=R/'build/r146'/(family+'-candidate.o')
  else:S.run([R/'kru',family+'-object',obj],capture_output=True,check=True)
  S.run(['ld','-shared','-o',so,obj,abi],check=True);l=C.CDLL(str(so));f=l.test_speed146_abi
  f.argtypes=[P,Z,P,Z,P,Z,P,Z];f.restype=C.c_int;q=l.kru_mp52_lowmem_scratch_limbs;q.argtypes=[Z,Z];q.restype=Z
  assert f(None,0,None,2,None,0,None,0)==0
  for an,bn in [(1,3),(33,33),(1023,1024),(1025,1025),(8193,4096),(20000,20000)]:
   for end in [False,True]:
    need=q(an,bn);maps=[];ptr=[]
    for n in [an,bn,an+bn+2,max(need,1)]:
     m,p=guarded(n,end);maps.append(m);ptr.append(p)
     C.memset(p,0xa5,n*8)
    a,b,o,w=ptr
    for i in range(an):a[i]=rng.getrandbits(64)
    for i in range(bn):b[i]=rng.getrandbits(64)
    av=int.from_bytes(C.string_at(a,an*8),'little');bv=int.from_bytes(C.string_at(b,bn*8),'little')
    assert f(a,an,b,bn,o,an+bn+2,w,need)==0
    assert int.from_bytes(C.string_at(o,(an+bn)*8),'little')==av*bv
    assert o[an+bn]==o[an+bn+1]==0xa5a5a5a5a5a5a5a5;count+=1
    before=C.string_at(o,(an+bn+2)*8)
    checks=[(None,an,b,bn,o,an+bn+2,w,need,-1),(a,an,b,bn,a,an+bn,w,need,-2),
     (a,an,b,bn,o,an+bn-1,w,need,-4),(a,an,b,bn,o,(1<<64)-1,w,need,-1),
     (C.cast((1<<64)-8,P),an,b,bn,o,an+bn,w,need,-1)]
    if need:checks +=[(a,an,b,bn,o,an+bn,w,need-1,-4),(a,an,b,bn,o,an+bn,None,need,-1),
     (a,an,b,bn,o,an+bn,a,need,-2),(a,an,b,bn,o,an+bn+2,C.cast(C.byref(o.contents,(an+bn)*8),P),need,-2)]
    for args in checks:
     assert f(*args[:-1])==args[-1],(family,an,bn,args[-1]);assert C.string_at(o,(an+bn+2)*8)==before;errors+=1
    for m in maps:
     aa=C.addressof(C.c_char.from_buffer(m));assert lc.mprotect(aa,len(m),3)==0;m.close()
  # Force unsupported-ISA dispatch in test-only object, without claiming old hardware.
  if len(sys.argv)>1:
   cap=C.c_int.in_dll(l,'kru_ntt146_test_cap');cap.value=0
   an=bn=1025;need=q(an,bn);a=(U*an)(*([0xEADBEEF]*an));o=(U*(an+bn))();w=(U*need)()
   assert f(a,an,a,bn,o,an+bn,w,need)==0
   x=int.from_bytes(bytes(a),'little');assert int.from_bytes(bytes(o),'little')==x*x
   assert l.kru_mp52_speed_isa()==0;cap.value=-1;count+=1
result=dict(profile="lowmem",guarded_products=count,error_checks=errors,failures=[])
(R/'evidence/r147/lowmem-guards.json').write_text(json.dumps(result,indent=2)+'\n');print(result)
