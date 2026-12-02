#!/usr/bin/env python3
"""Public pinned native path: exact guard boundaries, ABI and prior checks remain."""
from pathlib import Path
import ctypes as C,mmap,subprocess,tempfile,json
ROOT=Path(__file__).resolve().parents[2];U=C.c_uint64;P=C.POINTER(U);Z=C.c_size_t;MASK=(1<<64)-1;page=mmap.PAGESIZE
libc=C.CDLL(None);libc.mprotect.argtypes=[C.c_void_p,Z,C.c_int]
def guarded(n,end):
 payload=((n*8+page-1)//page)*page;m=mmap.mmap(-1,payload+2*page,prot=3);addr=C.addressof(C.c_char.from_buffer(m));assert libc.mprotect(addr,page,0)==0 and libc.mprotect(addr+page+payload,page,0)==0
 p=C.cast(addr+page+(payload-n*8 if end else 0),P)
 return m,p
checks=errors=0
with tempfile.TemporaryDirectory() as td:
 d=Path(td);src=d/'abi.S';src.write_text((ROOT/'tests/r143/abi.S').read_text().replace('test_rect143_abi','test_mul144_abi').replace('call kru_mp52_mul_rect','call kru_mp52_mul'));abi=d/'abi.o';subprocess.run(['as','--64','-o',abi,src],check=True)
 for family in ('math52','bigint53'):
  obj=d/(family+'.o');so=d/(family+'.so');subprocess.run([ROOT/'kru','runtime','object',family,obj],check=True,capture_output=True);subprocess.run(['ld','-shared','-o',so,obj,abi],check=True)
  lib=C.CDLL(str(so));f=lib.test_mul144_abi;f.argtypes=[P,P,P,Z,P,Z];f.restype=C.c_int;raw=lib.kru_mp52_mul;raw.argtypes=f.argtypes;raw.restype=C.c_int;q=lib.kru_mp52_scratch_limbs;q.argtypes=[Z];q.restype=Z
  assert f(None,None,None,0,None,0)==0
  for n in (511,512,513,777,1024,4095,4096,4097,8192):
   for end in (False,True):
    need=q(n);memory=[];p=[]
    for count in (n,n,2*n,need):
     m,ptr=guarded(count,end);memory.append(m);p.append(ptr)
     for i in range(count):ptr[i]=MASK
    p[0][0]=MASK-16 # R-17
    for i in range(n):p[1][i]=0 if i<n-1 else 1
    want=((1<<(64*n))-17)*(1<<(64*(n-1)))
    for swap in (False,True):
     assert f(p[1],p[0],p[2],n,p[3],need)==0 if swap else f(p[0],p[1],p[2],n,p[3],need)==0
     assert all(p[2][i]==((want>>(64*i))&MASK) for i in range(2*n));checks+=1
    before=bytes(C.string_at(p[2],16*n));assert raw(p[0],p[1],p[2],n,p[3],need-1)==-4 and bytes(C.string_at(p[2],16*n))==before;errors+=1
    assert raw(p[0],p[1],p[2],n,None,need)==-1 and bytes(C.string_at(p[2],16*n))==before;errors+=1
    input_before=bytes(C.string_at(p[0],8*n));assert raw(p[0],p[1],p[0],n,p[3],need)==-2 and bytes(C.string_at(p[0],8*n))==input_before;errors+=1
    # A late near-miss must correctly use the generic full multiplication.
    p[0][n-1]^=1;x=sum(p[0][i]<<(64*i) for i in range(n));want=x*(1<<(64*(n-1)));assert f(p[0],p[1],p[2],n,p[3],need)==0;assert all(p[2][i]==((want>>(64*i))&MASK) for i in range(2*n));checks+=1
    for m in memory:
     addr=C.addressof(C.c_char.from_buffer(m));assert libc.mprotect(addr,len(m),3)==0;m.close()
result=dict(guarded_product_abi_calls=checks,prior_error_checks=errors,zero_abi_calls=2,failures=[]);(ROOT/'evidence/r145/guarded-public.json').write_text(json.dumps(result,indent=2)+'\n');print(result)
