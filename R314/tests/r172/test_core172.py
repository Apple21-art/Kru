#!/usr/bin/env python3
"""Independent Linux SysV ABI tests of R172 freestanding assembly.

Uses host ld/ctypes only as a development oracle; shipped Kru uses pinned
native relocatable objects with no host compiler dependency.
"""
import ctypes as C
import os
from pathlib import Path
import random
import tempfile
import subprocess
import struct
import time

ROOT=Path(__file__).resolve().parents[2]
OBJ=ROOT/'runtime/core172/core172.o'
U=C.c_uint64
V=C.c_void_p
I=C.c_int
P=lambda x:C.POINTER(x)

class Arena(C.Structure):
    _fields_=[('base',V),('capacity',U),('used',U)]


def main():
    checks=0
    rng=random.Random(1720172)
    with tempfile.TemporaryDirectory(prefix='kru-r172-') as td:
        td=Path(td); so=td/'core172.so'
        subprocess.run(['ld','-shared','-z','noexecstack','-o',str(so),str(OBJ)],check=True)
        lib=C.CDLL(str(so))
        def api(name,types):
            f=getattr(lib,'kru_'+name+'172'); f.argtypes=types;f.restype=C.c_int64
            return f
        mmap=api('mem_map',[U,P(V)]); munmap=api('mem_unmap',[V,U]); protect=api('mem_protect',[V,U,I])
        ai=api('arena_init',[P(Arena),U]); take=api('arena_take',[P(Arena),U,U,P(V)])
        reset=api('arena_reset',[P(Arena)]);drop=api('arena_drop',[P(Arena)])
        sl=api('slice',[V,U,U,U,P(V)])
        get8=api('u8_load',[V,U,U,P(C.c_uint32)]);put8=api('u8_store',[V,U,U,C.c_uint32])
        get64=api('le64_load',[V,U,U,P(U)]);put64=api('le64_store',[V,U,U,U])
        op=api('file_open',[V,I,I,P(I)]);cl=api('file_close',[I])
        rd=api('file_pread',[I,V,U,U,P(U)]);wr=api('file_pwrite_all',[I,V,U,U,P(U)])
        clock=api('clock_mono_ns',[P(U)])
        # Direct maps: zero-filled, writable, mprotect W^X and checked unmap.
        base=V(123)
        assert mmap(0,C.byref(base))==-22 and base.value==123;checks+=1
        assert mmap(4096,C.byref(base))==0 and base.value!=0;checks+=1
        addr=base.value
        a=(C.c_ubyte*4096).from_address(addr)
        assert not any(a);checks+=1
        for i in range(4096):a[i]=(i*17)&255
        assert protect(addr,4096,3)==0 and protect(addr,4096,7)==-22;checks+=2
        assert protect(addr+1,4096,1)==-22;checks+=1
        assert munmap(addr+1,4096)==-22 and munmap(addr,4096)==0;checks+=2
        assert mmap(4096,None)==-22 and munmap(0,4096)==-22;checks+=2
        assert mmap(U(2**64-1),C.byref(base))!=0;checks+=1
        # Arena: deterministic alignment, bounds, atomic errors and reset.
        arena=Arena(); assert ai(C.byref(arena),65536)==0;checks+=1
        assert arena.capacity==65536 and arena.used==0 and arena.base;checks+=1
        allocations=[]
        for i in range(1500):
            size=rng.randrange(0,75);align=1<<rng.randrange(0,7)
            old=arena.used;out=V(1234)
            status=take(C.byref(arena),size,align,C.byref(out))
            if status==0:
                assert out.value%align==0 and old<=arena.used<=arena.capacity
                assert (out.value+size)<=arena.base+arena.capacity
                allocations.append((out.value,size))
            else:
                assert status==-34 and out.value==1234 and arena.used==old
            checks+=1
        old=arena.used;out=V(444)
        assert take(C.byref(arena),1,3,C.byref(out))==-22 and arena.used==old and out.value==444;checks+=1
        assert take(C.byref(arena),65537,1,C.byref(out))==-34 and arena.used==old;checks+=1
        assert reset(C.byref(arena))==0 and arena.used==0;checks+=1
        assert take(C.byref(arena),65536,1,C.byref(out))==0;checks+=1
        assert take(C.byref(arena),1,1,C.byref(out))==-34;checks+=1
        assert drop(C.byref(arena))==0 and not arena.base and arena.used==0;checks+=1
        assert drop(C.byref(arena))==-22;checks+=1
        # Checked little-endian and byte arrays + slices.
        b=bytearray(rng.randbytes(4096));buffer=(C.c_ubyte*4096).from_buffer(b)
        p=C.addressof(buffer)
        for i in range(30000):
            ix=rng.randrange(0,4130); val=rng.getrandbits(64)
            x=C.c_uint32(0xfeedbeef);y=U(0x12345678ABCDEF01)
            st=get8(p,len(b),ix,C.byref(x))
            assert st==(0 if ix<len(b) else -34)
            if st==0:assert x.value==b[ix]
            else:assert x.value==0xfeedbeef
            if ix<len(b):
                assert put8(p,len(b),ix,val&255)==0
                b[ix]=val&255
                assert buffer[ix]==val&255
            if i%3==0:
                st=get64(p,len(b),ix,C.byref(y))
                assert st==(0 if ix+8<=len(b) else -34)
                if st==0:assert y.value==int.from_bytes(b[ix:ix+8],'little')
                else:assert y.value==0x12345678ABCDEF01
            if i%7==0:
                st=put64(p,len(b),ix,val)
                assert st==(0 if ix+8<=len(b) else -34)
                if st==0:b[ix:ix+8]=val.to_bytes(8,'little')
            if i%11==0:
                length=rng.randrange(0,50)
                out=V(999);st=sl(p,len(b),ix,length,C.byref(out))
                ok=ix<=len(b) and length<=len(b)-ix
                assert st==(0 if ok else -34)
                assert out.value==(p+ix if ok else 999)
            checks+=1
        x=C.c_uint32(333)
        assert get8(0,5,0,C.byref(x))==-22 and x.value==333;checks+=1
        assert put8(p,5,0,256)==-34 and b[0]==buffer[0];checks+=1
        assert get8(V(2**64-2),20,2,C.byref(x))==-22 and x.value==333;checks+=1
        assert sl(p,4,4,1,C.byref(base))==-34;checks+=1
        # Endian/narrow integer widths: i8/i16/u16/u32, checked and unaligned.
        widths=(
            ('i8',1,True,-128,127),('i16',2,True,-32768,32767),
            ('u16',2,False,0,65535),('u32',4,False,0,(1<<32)-1),
        )
        narrow={}
        for name,n,signed,lo,hi in widths:
            getter=api(name+'_load',[V,U,U,P(C.c_int32 if signed else C.c_uint32)])
            setter=api(name+'_store',[V,U,U,C.c_int32 if signed else C.c_uint32])
            narrow[name]=(getter,setter)
        for j in range(25000):
            ix=rng.randrange(0,len(b)+4)
            for name,n,signed,lo,hi in widths:
                getter,setter=narrow[name]
                value=C.c_int32(0x33333333) if signed else C.c_uint32(0x33333333)
                status=getter(p,len(b),ix,C.byref(value))
                assert status==(0 if ix+n<=len(b) else -34)
                if status==0:
                    assert value.value==int.from_bytes(b[ix:ix+n],'little',signed=signed)
                else:assert value.value==0x33333333
                if ix+n<=len(b) and j%7==0:
                    v=rng.randint(lo,hi)
                    assert setter(p,len(b),ix,v)==0
                    b[ix:ix+n]=v.to_bytes(n,'little',signed=signed)
                    assert bytes(buffer[ix:ix+n])==bytes(b[ix:ix+n])
                checks+=1
        x=C.c_int32(44)
        assert narrow['i8'][0](p,4,4,C.byref(x))==-34 and x.value==44;checks+=1
        assert narrow['i8'][1](p,len(b),0,128)==-34;checks+=1
        assert narrow['i8'][1](p,len(b),0,-129)==-34;checks+=1
        assert narrow['i16'][1](p,len(b),0,32768)==-34;checks+=1
        assert narrow['u16'][1](p,len(b),0,65536)==-34;checks+=1
        # File offsets and EOF independent of file position; no silent partial writes.
        fpath=td/'data.bin';raw=os.fsencode(fpath)+b'\0';cstring=C.create_string_buffer(raw)
        fd=I(877)
        flags=os.O_CREAT|os.O_RDWR|os.O_TRUNC|os.O_CLOEXEC
        assert op(C.addressof(cstring),flags,0o600,C.byref(fd))==0 and fd.value>=0;checks+=1
        payload=rng.randbytes(100000);buf=C.create_string_buffer(payload)
        written=U(123)
        assert wr(fd.value,C.addressof(buf),len(payload),100,C.byref(written))==0 and written.value==len(payload);checks+=1
        dst=C.create_string_buffer(100000);nr=U(999)
        assert rd(fd.value,C.addressof(dst),len(payload),100,C.byref(nr))==0
        assert nr.value==len(payload) and dst.raw[:len(payload)]==payload;checks+=2
        assert rd(fd.value,C.addressof(dst),len(payload),200000,C.byref(nr))==0 and nr.value==0;checks+=1
        assert wr(fd.value,0,0,0,C.byref(written))==0 and written.value==0;checks+=1
        assert rd(fd.value,0,0,0,C.byref(nr))==0 and nr.value==0;checks+=1
        assert rd(fd.value,0,1,0,C.byref(nr))==-22 and nr.value==0;checks+=1
        assert cl(fd.value)==0;checks+=1
        nr.value=987
        assert rd(fd.value,C.addressof(dst),10,0,C.byref(nr))==-9 and nr.value==987;checks+=1
        missing=I(434)
        missbuf=C.create_string_buffer(os.fsencode(td/'missing')+b'\0')
        assert op(C.addressof(missbuf),os.O_RDONLY,0,C.byref(missing))==-2 and missing.value==434;checks+=1
        assert cl(-1)==-9;checks+=1
        assert fpath.read_bytes()==(b'\0'*100)+payload;checks+=1
        # Monotonic nanos returns valid values with a one-way API.
        t0=U(); t1=U()
        assert clock(C.byref(t0))==0 and clock(C.byref(t1))==0 and t1.value>=t0.value>0;checks+=1
        assert clock(None)==-22;checks+=1
        print(f'PASS {checks:,} ABI and numerical/behavior assertions; object {OBJ.stat().st_size} bytes')

if __name__=='__main__':main()
