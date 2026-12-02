#!/usr/bin/env python3
"""Guard exact buffer boundaries and callee-saved state for both operand orders."""
from pathlib import Path
import ctypes as C,mmap,json,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[2];U=C.c_uint64;P=C.POINTER(U);MASK=(1<<64)-1
libc=C.CDLL(None);libc.mprotect.argtypes=[C.c_void_p,C.c_size_t,C.c_int]
def main():
 cases=0;page=mmap.PAGESIZE
 with tempfile.TemporaryDirectory() as td:
  d=Path(td);obj=d/'runtime.o';abi=d/'abi.o';so=d/'test.so'
  subprocess.run([ROOT/'kru','runtime','object','bigint53',obj],check=True,capture_output=True);subprocess.run(['as','--64','-o',abi,ROOT/'tests/r143/abi.S'],check=True);subprocess.run(['ld','-shared','-o',so,obj,abi],check=True)
  f=C.CDLL(str(so)).test_rect143_abi;f.argtypes=[P,C.c_size_t,P,C.c_size_t,P,C.c_size_t];f.restype=C.c_int
  assert f(None,0,None,MASK,None,MASK)==0
  for an,bn in [(1,1),(1,2),(1,3),(1,4),(1,7),(1,16),(1,127),(2,127),(3,127),(7,128),(16,64),(31,33),(127,127)]:
   for swap in (False,True):
    n,m=(bn,an) if swap else (an,bn)
    for end in (False,True):
     buffers=[];ptrs=[]
     for size in (n,m,n+m):
      mem=mmap.mmap(-1,3*page,prot=3);addr=C.addressof(C.c_char.from_buffer(mem));assert libc.mprotect(addr,page,0)==0 and libc.mprotect(addr+2*page,page,0)==0
      ptr=C.cast(addr+(2*page-size*8 if end else page),P)
      for i in range(size):ptr[i]=MASK
      buffers.append(mem);ptrs.append(ptr)
     assert f(ptrs[0],n,ptrs[1],m,ptrs[2],n+m)==0
     expected=((1<<(n*64))-1)*((1<<(m*64))-1)
     assert all(ptrs[2][i]==((expected>>(i*64))&MASK) for i in range(n+m));cases+=1
     for mem in buffers:
      addr=C.addressof(C.c_char.from_buffer(mem));assert libc.mprotect(addr,3*page,3)==0;mem.close()
 result=dict(guarded_calls=cases,abi_sentinel_calls=cases+1,failures=[]);(ROOT/'evidence/r143/guards.json').write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result))
if __name__=='__main__':main()
