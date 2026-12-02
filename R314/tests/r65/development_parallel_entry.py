#!/usr/bin/env python3
"""Atlas R65: exhaustive low-argument live-set tests for SysV parallel copies.

Development-only independent ctypes full-width ABI oracle. The compiler,
backend and bootstrapping never invoke Python or a host assembler.
"""
from pathlib import Path
import ctypes as C
import mmap
import random
import struct
import subprocess
import tempfile
import sys

ROOT = Path(__file__).resolve().parents[2]
RNG = random.Random(0x651ACE)
MACHINE = Path(sys.argv[1]).resolve() if len(sys.argv)>1 else ROOT/'build/bootstrap/kru-machine37.elf'
variants = calls = frameless5 = frameless6 = 0
for typ in ('u64','i64','u32','i32'):
    width = 32 if '32' in typ else 64
    boundary = (1 << width) - 1
    for n in (5,6):
        with tempfile.TemporaryDirectory(prefix='kru-r65-') as d:
            wd=Path(d)
            for live_mask in range(1,1<<n):
                fields=','.join(f'a{i}:{typ}' for i in range(n))
                terms=[f'a{i}*{2*i+3}{typ}' for i in range(n) if (live_mask>>i)&1]
                src=f'fn leaf({fields})->{typ}{{ret '+ '+'.join(terms) +'}\npub fn main()->i32{ret 0}\n'
                (wd/'p.kru').write_text(src)
                cp=subprocess.run([ROOT/'kru','typed-machine',wd/'p.kru',wd/'p.mach'],capture_output=True,timeout=20)
                assert cp.returncode==0,(typ,n,live_mask,cp.stderr.decode())
                cp=subprocess.run([MACHINE],input=(wd/'p.mach').read_bytes(),capture_output=True,timeout=20)
                assert cp.returncode==0,(typ,n,live_mask,cp.stderr.decode())
                img=cp.stdout
                main_entry=0x209+struct.unpack_from('<i',img,0x205)[0]
                leaf_entry=img.index(b'\xc3',main_entry)+1
                no_frame=img[leaf_entry]!=0x55
                if n==5 and no_frame:frameless5+=1
                if n==6 and no_frame:frameless6+=1
                assert no_frame if live_mask.bit_count()<=1 else True,(typ,n,live_mask)
                region=mmap.mmap(-1,len(img),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC)
                region.write(img)
                addr=C.addressof(C.c_char.from_buffer(region))+leaf_entry
                fn=C.CFUNCTYPE(C.c_uint64,*([C.c_uint64]*n))(addr)
                vectors=[[0]*n,[boundary]*n,[1]*n,[boundary-1]*n,[1<<(width-1)]*n]
                vectors+= [[RNG.getrandbits(width) for _ in range(n)] for _ in range(12)]
                for xs in vectors:
                    want=sum(xs[i]*(2*i+3) for i in range(n) if live_mask>>i&1)&boundary
                    got=fn(*xs)&boundary
                    assert got==want,(typ,n,live_mask,[hex(x) for x in xs],hex(got),hex(want))
                    calls+=1
                del fn
                region.close()
                variants+=1
        print(f'PASS {typ}, {n} args, {2**n-1} distinct live sets',flush=True)
# Exercise source-level formal signatures with 7, 8, and 12 parameters.
# Dead stack arguments are harmless; a genuinely used stack parameter must
# retain the original framed entry and load its correct SysV stack slot.
long_entries=0
for typ in ('u64','i64','u32','i32'):
    width=32 if '32' in typ else 64
    boundary=(1<<width)-1
    for n in (7,8,12):
        with tempfile.TemporaryDirectory(prefix='kru-r65-stack-') as d:
            wd=Path(d)
            for mask in (1,2,8,0b101011,0b111110,0b111111,1<<6,1<<(n-1)):
                fields=','.join(f'a{i}:{typ}' for i in range(n))
                expr='+'.join(f'a{i}*{2*i+3}{typ}' for i in range(n) if mask>>i&1)
                (wd/'p.kru').write_text(f'fn leaf({fields})->{typ}{{ret {expr}}}\npub fn main()->i32{{ret 0}}\n')
                cp=subprocess.run([ROOT/'kru','typed-machine',wd/'p.kru',wd/'p.mach'],capture_output=True,timeout=20)
                assert cp.returncode==0,(typ,n,mask,cp.stderr.decode())
                cp=subprocess.run([MACHINE],input=(wd/'p.mach').read_bytes(),capture_output=True,timeout=20)
                assert cp.returncode==0,(typ,n,mask,cp.stderr.decode())
                img=cp.stdout
                main_entry=0x209+struct.unpack_from('<i',img,0x205)[0]
                leaf_entry=img.index(b'\xc3',main_entry)+1
                no_frame=img[leaf_entry]!=0x55
                expect_frame=(mask.bit_count()>5) or (mask>>6 != 0)
                assert no_frame!=expect_frame,(typ,n,mask,no_frame)
                reg=mmap.mmap(-1,len(img),prot=7);reg.write(img)
                fn=C.CFUNCTYPE(C.c_uint64,*([C.c_uint64]*n))(C.addressof(C.c_char.from_buffer(reg))+leaf_entry)
                for xs in ([[boundary]*n,[0]*n]+[[RNG.getrandbits(width) for _ in range(n)] for _ in range(12)]):
                    want=sum(xs[i]*(2*i+3) for i in range(n) if mask>>i&1)&boundary
                    got=fn(*xs)&boundary
                    assert got==want,(typ,n,mask,hex(got),hex(want))
                    calls+=1
                del fn;reg.close()
                variants+=1
                long_entries+=1
        print(f'PASS {typ}, {n} arguments, dead-stack optimization and live-stack fallback',flush=True)
assert frameless5>0 and frameless6>0
print(f'R65 parallel entry PASS: {variants} distinct compiled programs, {calls} full-width independent calls, {frameless5} five-argument and {frameless6} six-argument frame-free layouts; {long_entries} stack-signature cases')
