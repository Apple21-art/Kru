#!/usr/bin/env python3
"""Freestanding memory + syscall ABI oracle; development-only ctypes driver."""
import ctypes as C
import os
from pathlib import Path
import random
import subprocess
import tempfile
ROOT=Path(__file__).resolve().parents[2]


def main():
    with tempfile.TemporaryDirectory() as td:
        td=Path(td)
        obj=td/'core.o';so=td/'core.so'
        subprocess.run(['as','--64','-o',str(obj),str(ROOT/'runtime/core170/core170.S')],check=True)
        subprocess.run(['ld','-shared','-z','noexecstack','-o',str(so),str(obj)],check=True)
        lib=C.CDLL(str(so))
        U=C.c_uint64
        V=C.c_void_p
        def fun(name,args):
            f=getattr(lib,'kru_'+name+'170');f.argtypes=args;f.restype=C.c_int64;return f
        move=fun('memmove',[V,V,U]);zero=fun('memzero',[V,U]);equal=fun('memequal',[V,V,U])
        write=fun('linux_write_all',[C.c_int,V,U]);read=fun('linux_read_some',[C.c_int,V,U,C.POINTER(U)])
        rng=random.Random(0x170C0DE)
        count=0
        for j in range(20000):
            size=rng.randrange(1,200)
            initial=bytearray(rng.randbytes(size+100))
            src=rng.randrange(0,len(initial)-size+1)
            dst=rng.randrange(0,len(initial)-size+1)
            expected=initial[:]
            expected[dst:dst+size]=initial[src:src+size]
            arr=(C.c_ubyte*len(initial)).from_buffer_copy(initial)
            ptr=C.addressof(arr)
            assert move(ptr+dst,ptr+src,size)==0
            assert bytes(arr)==expected
            assert equal(ptr+dst,ptr+src,0)==0
            count+=2
            start=rng.randrange(len(arr));length=rng.randrange(0,len(arr)-start+1)
            assert zero(ptr+start,length)==0
            assert bytes(arr)[start:start+length]==b'\0'*length
            count+=1
        # Unmodified destination on checked errors: no actual deref happens.
        assert move(0,0,0)==0 and move(0,0,1)==-22
        assert zero(0,0)==0 and zero(0,1)==-22
        assert equal(0,0,0)==0 and equal(0,0,1)==-22
        arr=(C.c_ubyte*8)(*range(8));arr2=(C.c_ubyte*8)(*range(8))
        assert equal(C.addressof(arr),C.addressof(arr2),8)==0
        arr2[7]=0
        assert equal(C.addressof(arr),C.addressof(arr2),8)==1
        assert equal(0xffffffffffffffff,C.addressof(arr2),4)==-22
        count+=9
        # Testing write_all via regular file avoids a pipe deadlock on big writes.
        output=td/'output.bin';payload=rng.randbytes(250000)
        data=(C.c_ubyte*len(payload)).from_buffer_copy(payload)
        with output.open('wb') as f:
            assert write(f.fileno(),C.addressof(data),len(payload))==0
        assert output.read_bytes()==payload
        count+=2
        readbuf=(C.c_ubyte*200).from_buffer(bytearray(200))
        with output.open('rb') as f:
            n=U(777)
            assert read(f.fileno(),C.addressof(readbuf),200,C.byref(n))==0
            assert n.value==200 and bytes(readbuf)==payload[:200]
            assert read(f.fileno(),0,0,C.byref(n))==0 and n.value==0
            assert read(f.fileno(),0,20,C.byref(n))==-22 and n.value==0
            count+=4
        # Bad file descriptors must return a useful error without changing nread.
        n=U(777)
        assert read(-1,C.addressof(readbuf),100,C.byref(n))==-9 and n.value==777
        assert read(999999,C.addressof(readbuf),100,C.byref(n))==-9 and n.value==777
        assert write(-1,C.addressof(data),100)==-9
        count+=3
        print('PASS',count,'memory/I-O checks; source object',obj.stat().st_size,'bytes')
if __name__=='__main__':main()
