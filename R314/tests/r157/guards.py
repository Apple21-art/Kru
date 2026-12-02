"""Pinned dispatcher: guard pages, first-call CPUID, callee saves and DF."""
from pathlib import Path
import ctypes as C,mmap,random,json,subprocess as S,tempfile
R=Path(__file__).resolve().parents[2];U=C.c_uint64;P=C.POINTER(U);Z=C.c_size_t
pg=mmap.PAGESIZE;libc=C.CDLL(None);libc.mprotect.argtypes=[C.c_void_p,Z,C.c_int]
def guarded(n,end):
 size=(n*8+pg-1)//pg*pg;m=mmap.mmap(-1,size+2*pg,prot=3);a=C.addressof(C.c_char.from_buffer(m))
 assert libc.mprotect(a,pg,0)==libc.mprotect(a+pg+size,pg,0)==0
 return m,C.cast(a+pg+(size-n*8 if end else 0),P)
def close(m):
 assert libc.mprotect(C.addressof(C.c_char.from_buffer(m)),len(m),3)==0;m.close()
count=0;g=random.Random(157)
with tempfile.TemporaryDirectory() as td:
 d=Path(td);obj=d/'pinned.o';S.run([R/'kru','bigint53-object',obj],check=True,capture_output=True)
 text=(R/'tests/r146/abi.S').read_text().replace('test_speed146_abi','check157').replace('call kru_mp52_mul_speed','call kru_submul148')
 text=text.replace(' mov rax,[rsp+80]\n mov [rsp],rax\n mov rax,[rsp+88]\n mov [rsp+8],rax\n','')
 src=d/'abi.S';src.write_text(text);S.run(['as','--64','-o',d/'abi.o',src],check=True)
 S.run(['ld','-shared','-z','noexecstack','-o',d/'check.so',d/'abi.o',obj],check=True)
 f=C.CDLL(str(d/'check.so')).check157;f.argtypes=[P,P,Z,U];f.restype=C.c_int
 assert f(None,None,0,0)==0
 # n32 first: exercises argument and RBX preservation during cold CPUID.
 for n in [32,1,2,3,4,15,16,31,33,63,64,65,127,128,129,1024,4097]:
  for end in [False,True]:
   for pattern in range(4):
    pairs=[guarded(n+1,end),guarded(n,end)];a,b=[p for m,p in pairs]
    q=[0,1,(1<<64)-1,g.getrandbits(64)][pattern];M=1<<(64*(n+1))
    x=[0,M-1,g.getrandbits(64*(n+1)),M-1][pattern]
    v=[0,(1<<(64*n))-1,g.getrandbits(64*n),(1<<(64*n))-1][pattern]
    C.memmove(a,x.to_bytes((n+1)*8,'little'),(n+1)*8);C.memmove(b,v.to_bytes(n*8,'little'),n*8)
    rc=f(a,b,n,q);e=x-q*v
    assert rc==int(e<0) and int.from_bytes(C.string_at(a,(n+1)*8),'little')==e%M,(n,end,pattern,rc)
    assert C.string_at(b,n*8)==v.to_bytes(n*8,'little');count+=1
    for m,p in pairs:close(m)
print(json.dumps({'guarded_calls':count,'zero_null':True,'ABI':'all callee-save sentinels, DF, cold and cached CPUID, baseline/tails/ADX boundaries'}))
