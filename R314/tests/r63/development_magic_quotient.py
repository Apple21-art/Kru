#!/usr/bin/env python3
"""Differential oracle for R63 generalized constant u64 quotient lowering.

First-party Kru stages produce the native program. Python is exclusively a
separate full-width verifier, not part of the compiler or its bootstrap.
"""
from pathlib import Path
import ctypes as C
import mmap
import random
import struct
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
R = random.Random(0x63BADA55)
MASK = (1 << 64) - 1
SEED_DIVISORS = [3,5,6,7,9,10,11,13,14,15,17,19,21,23,27,31,33,37,42,63,65,
                 127,129,255,257,511,513,999,1000,1023,1025,4095,4097,65535,
                 65537,99991,1000003,2147483645,2147483646,2147483647]
DIVISORS = sorted(set(SEED_DIVISORS + [R.randrange(3,2147483648) for _ in range(170)]))
DIVISORS = [d for d in DIVISORS if d & (d-1)]


def run(blob, divisor, values):
    assert blob.startswith(b'\x7fELF')
    entry = 0x209 + struct.unpack_from('<i',blob,0x205)[0]
    m = mmap.mmap(-1,len(blob),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC)
    m.write(blob)
    fn = C.CFUNCTYPE(C.c_uint64,C.c_uint64)(C.addressof(C.c_char.from_buffer(m))+entry)
    try:
        for x in values:
            got=fn(x)
            assert got == x//divisor, (divisor,hex(x),hex(got),hex(x//divisor))
    finally:
        del fn
        m.close()


def main():
    cases=checks=0
    saw_add_marker=saw_simple=False
    with tempfile.TemporaryDirectory(prefix='kru-r63-quot-') as td:
        p=Path(td)
        for d in DIVISORS:
            (p/'case.kru').write_text(f'pub fn main(x:u64)->u64{{ret x/{d}u64}}')
            subprocess.run([ROOT/'kru','typed-machine',p/'case.kru',p/'case.kmach'],
                           check=True,capture_output=True)
            image=subprocess.run([ROOT/'build/bootstrap/kru-machine37.elf'],
                                 input=(p/'case.kmach').read_bytes(),capture_output=True,check=True).stdout
            assert b'\x48\xf7\xe1' in image,(d,'high-half MUL missing')
            add_marker = b'\x48\x29\xd1\x48\xd1\xe9\x48\x01\xca' in image
            saw_add_marker |= add_marker
            saw_simple |= not add_marker
            values=[0,1,2,d-1,d,d+1,2*d-1,2*d,2*d+1,MASK//2,
                    (1<<63)-1,1<<63,(1<<63)+1,MASK-1,MASK]
            values += [R.getrandbits(64) for _ in range(70)]
            run(image,d,values)
            cases+=1;checks+=len(values)
    assert saw_add_marker and saw_simple, 'both exact lowering variants must be exercised'
    print(f'R63 generalized magic quotient PASS: {cases} different divisors; {checks} full-width native calls; both magic variants')

if __name__=='__main__':main()
