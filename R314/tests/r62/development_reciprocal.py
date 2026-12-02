#!/usr/bin/env python3
"""Native full-width u64 constant-division oracle; R62 developer test.

Checks x86-64 emitted by the *actual* source -> typed machine -> ELF
pipeline, called through SysV without relying on exit-code truncation.
The Kru production compiler neither requires nor invokes Python or C.
"""
from pathlib import Path
import ctypes as C
import mmap
import random
import struct
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
RNG = random.Random(0xA62C0FFEE)
MASK = (1 << 64)-1
DIVISORS = [3,5,6,7,9,10,11,13,14,15,17,19,21,23,24,25,27,31,33,37,42,51,63,65,97,
            99,100,127,129,255,257,511,513,999,1000,1023,1025,4095,4097,65535,
            65537,99991,1000003,2147483645,2147483646,2147483647]


def source_for(divisor, op, variant):
    if variant == 'leaf':
        return f'pub fn main(x:u64)->u64{{ret x{op}{divisor}u64}}'
    # In loops, value flows through joins and is not just an argument return.
    return (f'pub fn main(x:u64)->u64{{var a:=x;var j:=0;'
            f'while j<3{{a=(a{op}{divisor}u64)^(a>>7u64);j+=1}}ret a}}')


def oracle(x, divisor, op, variant):
    def once(a):
        result = a // divisor if op=='/' else a % divisor
        return result if variant=='leaf' else result ^ (a >> 7)
    x &= MASK
    for _ in range(1 if variant=='leaf' else 3):
        x = once(x) & MASK
    return x


def emit(source, path):
    path.write_text(source)
    machine = path.with_suffix('.kmach')
    subprocess.run([ROOT/'kru','typed-machine',path,machine],check=True,capture_output=True)
    result = subprocess.run([ROOT/'build/bootstrap/kru-machine37.elf'],
                            input=machine.read_bytes(),capture_output=True,check=True)
    return result.stdout


def verify_image(blob, values, divisor, op, variant):
    assert blob.startswith(b'\x7fELF')
    entry = 0x209 + struct.unpack_from('<i',blob,0x205)[0]
    mem = mmap.mmap(-1,len(blob),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC)
    try:
        mem.write(blob)
        fn = C.CFUNCTYPE(C.c_uint64,C.c_uint64)(C.addressof(C.c_char.from_buffer(mem))+entry)
        for x in values:
            got=fn(x & MASK)
            expected=oracle(x,divisor,op,variant)
            assert got==expected,(divisor,op,variant,hex(x),hex(got),hex(expected))
        del fn
    finally:
        mem.close()


def main():
    cases=checks=0
    with tempfile.TemporaryDirectory(prefix='kru-r62-magic-') as temp:
        p=Path(temp)/'case.kru'
        for divisor in DIVISORS:
            for op in ['/','%']:
                for variant in ['leaf','loop']:
                    image=emit(source_for(divisor,op,variant),p)
                    # Machine-code evidence, not only matching runtime output.
                    assert b'\x48\xf7\xe1' in image, (divisor,op,variant,'MUL lowering missing')
                    # Varied quotient boundaries, max unsigned, high bit and
                    # deterministic random values independent of generated code.
                    edge=[0,1,2,divisor-1,divisor,divisor+1,2*divisor-1,
                          2*divisor,2*divisor+1, (1<<32)-1,1<<32,
                          (1<<63)-1,1<<63,(1<<63)+1,MASK-divisor,MASK-1,MASK]
                    edge += [RNG.getrandbits(64) for _ in range(79)]
                    verify_image(image,edge,divisor,op,variant)
                    cases+=1
                    checks+=len(edge)
    print(f'R62 reciprocal oracle PASS: {cases} native programs; {checks} full-width SysV calls')

if __name__=='__main__': main()
