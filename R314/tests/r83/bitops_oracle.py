#!/usr/bin/env python3
"""Independent, full-width bit-operation oracle; development-only Python.

Compiles one first-party Kru function per child process. Native calls are checked
against Python's arbitrary-precision integer semantics, never used by the Kru
compiler. A crash, hang or bad cast fails a named operation without killing
all other results or hiding a failing case.
"""
import argparse
import ctypes as C
import hashlib
import json
import mmap
import platform
import random
import struct
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OPERATIONS = ('rotl', 'rotr', 'popcount', 'clz', 'ctz', 'revbits', 'bswap', 'bitlen')
COUNTERS = {'popcount', 'clz', 'ctz', 'bitlen'}
ROTATES = {'rotl', 'rotr'}
SEED = 0x83B17
nrandom = 512


def expected(bits, op, x, count=None):
    mask = (1 << bits) - 1
    if op == 'rotl':
        k = count % bits
        return ((x << k) | (x >> (bits-k))) & mask
    if op == 'rotr':
        k = count % bits
        return ((x >> k) | (x << (bits-k))) & mask
    if op == 'popcount':
        return x.bit_count()
    if op == 'clz':
        return bits-x.bit_length()
    if op == 'ctz':
        return bits if x == 0 else (x & -x).bit_length()-1
    if op == 'revbits':
        return int(f'{x:0{bits}b}'[::-1], 2)
    if op == 'bswap':
        return int.from_bytes(x.to_bytes(bits//8, 'little'), 'big')
    if op == 'bitlen':
        return x.bit_length()
    raise ValueError(op)


def arguments(bits, op):
    mask = (1 << bits)-1
    edges = {0, 1, 2, 3, mask, mask-1, mask-2, mask//2, (1 << (bits-1)),
             (1 << (bits-1))-1, 0x55, 0xaa, 0x12345678, 0x87654321}
    for i in range(bits):
        edges.update((1 << i, (1 << i)-1, ((1 << i)+1) & mask, (~(1 << i)) & mask))
    edgevalues = sorted(n & mask for n in edges)
    r = random.Random(SEED ^ bits ^ sum(map(ord, op)))
    if op in ROTATES:
        amounts = (0, 1, 2, 7, 8, 15, 16, 31, 32, 33, 63, 64, 65,
                   127, 128, 255, 256, 0xffffffff)
        cases = [(x, n) for x in edgevalues for n in amounts]
        cases += [(r.getrandbits(bits), r.getrandbits(32)) for _ in range(nrandom)]
    else:
        cases = [(x,) for x in edgevalues]
        cases += [(r.getrandbits(bits),) for _ in range(nrandom)]
    return cases


def worker(bits, op):
    if bits not in (32,64) or op not in OPERATIONS:
        raise ValueError('unsupported bitops case')
    typ = f'u{bits}'
    ret = 'u32' if op in COUNTERS else typ
    rot = op in ROTATES
    out_dir = ROOT/'build/r83/oracle'
    out_dir.mkdir(parents=True, exist_ok=True)
    source = out_dir/f'{typ}-{op}.kru'
    executable = out_dir/f'{typ}-{op}.elf'
    params = f'a:{typ}' + (',b:u32' if rot else '')
    args = 'a,b' if rot else 'a'
    # Place main and tested before the imported function. The ABI offset
    # contract is checked before mapping the ELF as executable memory.
    source.write_text(f'pub fn main()->i32 {{ret 0}}\n'
                      f'fn tested({params})->{ret} {{ret math::{typ}::bitops::{op}({args})}}\n'
                      f'use std::math::{typ}::bitops::{op};\n')
    build = subprocess.run([ROOT/'kru','fast-build',source,executable],
                           stdout=subprocess.PIPE,stderr=subprocess.PIPE,
                           timeout=15)
    if build.returncode:
        raise AssertionError(f'build {typ}-{op}: {build.stderr.decode(errors="replace")}')
    binary = executable.read_bytes()
    if binary[:4] != b'\x7fELF' or binary[0x200:0x205] != bytes.fromhex('48 8b 3c 24 e8'):
        raise AssertionError('unexpected ELF layout; decline to call arbitrary offset')
    offset = 0x209 + struct.unpack_from('<i', binary, 0x205)[0]
    if binary[offset:offset+8] != bytes.fromhex('48 c7 c0 00 00 00 00 c3'):
        raise AssertionError('main entry no longer matches tested ABI contract')
    offset += 8
    if not 0 <= offset < len(binary):
        raise AssertionError('invalid native tested address')
    ctype = C.c_uint32 if bits==32 else C.c_uint64
    argtypes = (ctype,C.c_uint32) if rot else (ctype,)
    returntype = C.c_uint32 if op in COUNTERS else ctype
    code = mmap.mmap(-1,len(binary),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC)
    try:
        code.write(binary)
        fn = C.CFUNCTYPE(returntype,*argtypes)(C.addressof(C.c_char.from_buffer(code))+offset)
        vectors=arguments(bits,op)
        for v in vectors:
            want=expected(bits,op,*v)
            got=fn(*v)
            if got!=want:
                raise AssertionError(f'{typ}::{op}{v}: actual={got}, expected={want}')
        del fn
    finally:
        code.close()
    return {'type':typ,'operation':op,'calls':len(vectors),'elf_sha256':hashlib.sha256(binary).hexdigest()}


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--worker',nargs=2,metavar=('WIDTH','OP'))
    parser.add_argument('--json',type=Path,default=ROOT/'build/r83/bitops-oracle.json')
    args=parser.parse_args()
    if args.worker:
        print(json.dumps(worker(int(args.worker[0]),args.worker[1])))
        return 0
    if sys.platform!='linux' or platform.machine()!='x86_64':
        raise RuntimeError('Kru R83 native oracle requires Linux x86-64')
    results=[]
    for bits in (32,64):
        for op in OPERATIONS:
            proc=subprocess.run([sys.executable,__file__,'--worker',str(bits),op],
                                stdout=subprocess.PIPE,stderr=subprocess.PIPE,text=True,timeout=35)
            if proc.returncode:
                raise AssertionError(f'{bits}-{op}: worker exit {proc.returncode}: {proc.stderr}')
            result=json.loads(proc.stdout)
            results.append(result)
            print(f"PASS {bits} {op}: {result['calls']} full-width calls",flush=True)
    report={'revision':'R83','seed':SEED,'platform':platform.platform(),
            'programs':len(results),'calls':sum(x['calls'] for x in results),
            'scope':'independent single-function library oracle; not source compiler 100k program gate',
            'results':results}
    args.json.parent.mkdir(parents=True,exist_ok=True)
    args.json.write_text(json.dumps(report,indent=2,sort_keys=True)+'\n')
    print(f"R83 bitops oracle PASS: {len(results)} programs, {report['calls']} full-width calls")
    return 0


if __name__=='__main__':
    sys.exit(main())
