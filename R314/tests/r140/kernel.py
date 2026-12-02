#!/usr/bin/env python3
"""Exact full-limb/carry, guard-page and callee-save checks of native base kernel.
A bad row initializer, carry update, tail bound or ABI clobber must fail.
"""
from pathlib import Path
import argparse,ctypes as C,json,mmap,os,random,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[2];U=C.c_uint64;P=C.POINTER(U);MASK=(1<<64)-1

def main():
 ap=argparse.ArgumentParser();ap.add_argument('--output',type=Path,default=ROOT/'evidence/r140/kernel.json');a=ap.parse_args();rng=random.Random(1400140);count=0;guarded=0
 with tempfile.TemporaryDirectory(prefix='kru-r140-kernel-') as td:
  d=Path(td);src=d/'kernel.S';src.write_text((ROOT/'runtime/math52/native_base140.S').read_text()+'''\n.text
.globl test_kernel
.type test_kernel,@function
test_kernel:
 jmp kru_base140
.globl test_abi
.type test_abi,@function
test_abi:
 push rbx
 push rbp
 push r12
 push r13
 push r14
 push r15
 sub rsp,8
 movabs rbx,0x123456789abcdef0
 movabs rbp,0x123456789abcdef0
 movabs r12,0x123456789abcdef0
 movabs r13,0x123456789abcdef0
 movabs r14,0x123456789abcdef0
 movabs r15,0x123456789abcdef0
 call kru_base140
 xor eax,eax
 movabs r8,0x123456789abcdef0
 cmp rbx,r8
 jne 1f
 cmp rbp,r8
 jne 1f
 cmp r12,r8
 jne 1f
 cmp r13,r8
 jne 1f
 cmp r14,r8
 jne 1f
 cmp r15,r8
 je 2f
1:mov eax,1
2:add rsp,8
 pop r15
 pop r14
 pop r13
 pop r12
 pop rbp
 pop rbx
 ret
.section .note.GNU-stack,"",@progbits
''')
  obj=d/'kernel.o';lib=d/'kernel.so';subprocess.run(['as','--64','-o',obj,src],check=True);subprocess.run(['ld','-shared','-o',lib,obj],check=True)
  dll=C.CDLL(str(lib));f=dll.test_kernel;f.argtypes=[P,P,P,C.c_size_t];f.restype=None;abi=dll.test_abi;abi.argtypes=f.argtypes;abi.restype=C.c_int
  assert not subprocess.check_output(['nm','-u',lib])
  f(None,None,None,0);assert abi(None,None,None,0)==0
  sizes=list(range(1,65))+[65,79,127,128,255,256,511,512]
  for n in sizes:
   for mode in range(10):
    x=(1<<(64*n))-1 if mode==0 else 0 if mode==1 else 1<<(64*n-1) if mode==2 else sum((MASK if i%2 else 0)<<(64*i) for i in range(n)) if mode==3 else rng.getrandbits(64*n)
    y=x if mode in (0,1,3) else (1<<(64*n))-1 if mode==2 else rng.getrandbits(64*n)
    aa=(U*n)(*[(x>>(64*i))&MASK for i in range(n)]);bb=(U*n)(*[(y>>(64*i))&MASK for i in range(n)]);out=(U*(2*n+2))(*([0xdeadbeef01234567]*(2*n+2)));p=C.cast(C.byref(out,8),P)
    assert abi(aa,bb,p,n)==0,('ABI',n,mode);want=x*y
    assert all(p[i]==((want>>(64*i))&MASK) for i in range(2*n)),('product',n,mode)
    assert out[0]==out[-1]==0xdeadbeef01234567,('canary',n,mode)
    # Inputs may alias each other, output may not alias either input.
    f(aa,aa,p,n);assert all(p[i]==(((x*x)>>(64*i))&MASK) for i in range(2*n)),('square alias',n,mode);count+=2
  libc=C.CDLL(None);libc.mprotect.argtypes=[C.c_void_p,C.c_size_t,C.c_int];page=mmap.PAGESIZE
  for n in (1,2,3,4,7,8,15,16,17,31,32,33,63,64,127,128):
   for end in (False,True):
    mem=[];ptr=[]
    for length in (n,n,2*n):
     m=mmap.mmap(-1,3*page,prot=3);addr=C.addressof(C.c_char.from_buffer(m));assert libc.mprotect(addr,page,0)==0;assert libc.mprotect(addr+2*page,page,0)==0
     offset=2*page-length*8 if end else page;p=C.cast(addr+offset,P);mem.append(m);ptr.append(p)
     for i in range(length):p[i]=MASK
    f(*ptr,n);want=((1<<(64*n))-1)**2;assert all(ptr[2][i]==((want>>(64*i))&MASK) for i in range(2*n));guarded+=1
    # Restore page permissions before releasing the Python mmap buffer.
    for m in mem:
     addr=C.addressof(C.c_char.from_buffer(m));assert libc.mprotect(addr,3*page,3)==0;m.close()
 result=dict(exact_products=count,guard_page_profiles=guarded,abi_sentinel_calls=count//2+1,seed=1400140,failures=[])
 a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result))
if __name__=='__main__':main()
