#!/usr/bin/env python3
"""Exact signed negative power-of-two differential over both machine widths."""
from pathlib import Path
import ctypes as C
import mmap
import random
import struct
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parents[2]
RNG=random.Random(0x620FF1)


def signed(x,bits):
    x &= (1<<bits)-1
    return x-(1<<bits) if x>>(bits-1) else x


def expected(x,d,op,bits):
    x=signed(x,bits)
    q=abs(x)//abs(d)
    if (x<0)!=(d<0):q=-q
    r=x-q*d
    return (q if op=='/' else r)&((1<<bits)-1)


def run(image,typ,bits,d,op,values):
    entry=0x209+struct.unpack_from('<i',image,0x205)[0]
    region=mmap.mmap(-1,len(image),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC)
    region.write(image)
    out_type=C.c_uint32 if bits==32 else C.c_uint64
    fn=C.CFUNCTYPE(out_type,C.c_uint64)(C.addressof(C.c_char.from_buffer(region))+entry)
    for x in values:
        got=fn(x&((1<<bits)-1))
        want=expected(x,d,op,bits)
        assert got==want,(typ,d,op,hex(x),hex(got),hex(want))
    del fn
    region.close()


def main():
    cases=calls=0
    with tempfile.TemporaryDirectory(prefix='kru-r62-neg-') as td:
        folder=Path(td)
        for typ,bits in [('i32',32),('i64',64)]:
            mask=(1<<bits)-1
            values=[0,1,2,3,4,5,7,8,15,31,127,256,1023,mask,mask-1,
                    1<<(bits-1),(1<<(bits-1))-1, (1<<(bits-1))+1]
            values+=[RNG.getrandbits(bits) for _ in range(80)]
            for d in [-2,-4,-8,-16,-256,-1024,-(1<<20),-(1<<30),-(1<<31)]:
                for op in ['/','%']:
                    src=f'pub fn main(x:{typ})->{typ}{{ret x{op}({d}{typ})}}'
                    # Kru accepts signed literals as unary minus outside the suffix.
                    src=f'pub fn main(x:{typ})->{typ}{{ret x{op}(-{abs(d)}{typ})}}'
                    (folder/'negative.kru').write_text(src)
                    p=subprocess.run([ROOT/'kru','typed-machine',folder/'negative.kru',folder/'negative.kmach'],capture_output=True)
                    if p.returncode:
                        raise RuntimeError((src,p.stderr.decode(errors='replace')))
                    p=subprocess.run([ROOT/'build/bootstrap/kru-machine37.elf'],input=(folder/'negative.kmach').read_bytes(),capture_output=True,check=True)
                    run(p.stdout,typ,bits,d,op,values)
                    cases+=1;calls+=len(values)
    print(f'R62 signed negative power-of-two oracle PASS: {cases} programs; {calls} full-width native calls')

if __name__=='__main__': main()
