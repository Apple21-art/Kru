#!/usr/bin/env python3
"""Independent full-width oracle for R61 power-of-two division lowering.

Development only. Calls the freshly generated native function through SysV;
no C/LLVM/GCC/Python compiler participates in the Kru build pipeline.
"""
from pathlib import Path
import ctypes as C
import mmap
import random
import struct
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
R = random.Random(0x61A11)
MASK32 = (1 << 32) - 1
MASK64 = (1 << 64) - 1

def signed(x, bits):
    x &= (1 << bits) - 1
    return x - (1 << bits) if x >> (bits - 1) else x

def div_trunc(x, d):
    return (-1 if x < 0 else 1) * (abs(x) // d)

def oracle(x, divisor, op, bits, is_unsigned):
    x = x & ((1 << bits) - 1) if is_unsigned else signed(x, bits)
    if op == '*':
        return (x * divisor) & ((1 << bits) - 1)
    quotient = x // divisor if is_unsigned else div_trunc(x, divisor)
    return (quotient if op == '/' else x - quotient * divisor) & ((1 << bits) - 1)

def compile_case(source, folder):
    src = folder / 'case.kru'
    mid = folder / 'case.kmach'
    src.write_text(source)
    subprocess.run([ROOT / 'kru', 'typed-machine', src, mid], check=True, capture_output=True)
    return mid.read_bytes()

def emit(backend, mach):
    cp = subprocess.run([backend], input=mach, capture_output=True, timeout=10)
    assert cp.returncode == 0, (cp.returncode, cp.stderr)
    assert cp.stdout.startswith(b'\x7fELF')
    return cp.stdout

def run_entry(image, seeds, expected, bits):
    # Map a full freestanding ELF image at an arbitrary executable address:
    # its position-independent calls and branches remain relative.
    offset = 0x209 + struct.unpack_from('<i', image, 0x205)[0]
    mem = mmap.mmap(-1, len(image), prot=mmap.PROT_READ | mmap.PROT_WRITE | mmap.PROT_EXEC)
    mem.write(image)
    fn = C.CFUNCTYPE(C.c_uint32 if bits == 32 else C.c_uint64, C.c_uint64)(
        C.addressof(C.c_char.from_buffer(mem)) + offset)
    for seed in seeds:
        actual = fn(seed & ((1 << bits) - 1))
        want = expected(seed)
        assert actual == want, (hex(seed & MASK64), hex(actual), hex(want))
    del fn
    mem.close()

def test(backend, label):
    programs = entries = 0
    with tempfile.TemporaryDirectory(prefix='kru-r61-') as td:
        tmp = Path(td)
        for typ, bits, unsigned in [('i32', 32, False), ('u32', 32, True),
                                    ('i64', 64, False), ('u64', 64, True)]:
            for d in [1, 2, 4, 8, 16, 32, 256, 1024, 65536, 1 << 20, 1 << 30]:
                for op in ('/', '%', '*'):
                    # A CFG loop deliberately bypasses the specialized leaf path.
                    src = (f'pub fn main(x:{typ})->{typ}{{var a:=x;var j:=0;'
                           f'while j<2{{a=a{op}{d}{typ};j+=1}}ret a}}')
                    wire = compile_case(src, tmp)
                    image = emit(backend, wire)
                    edge = [0, 1, 2, 3, 7, 8, 9, 15, 31, MASK32, 1 << 31,
                            1 << 63, MASK64, (1 << bits) - 1, 1 << (bits - 1)]
                    seeds = edge + [R.getrandbits(64) for _ in range(48)]
                    def expected(seed, op=op, d=d, bits=bits, u=unsigned):
                        a = seed
                        for _ in range(2):
                            a = oracle(a, d, op, bits, u)
                        return a
                    
                    try:
                        run_entry(image, seeds, expected, bits)
                    except AssertionError as exc:
                        raise AssertionError((typ,d,op,src,exc)) from exc
                    programs += 1
                    entries += len(seeds)
    print(f'{label}: {programs} full-width native programs and {entries} independent SysV entries PASS')

if __name__ == '__main__':
    test(ROOT / 'build/bootstrap/kru-machine37.elf', 'R61 power-of-two arithmetic differential')
