#!/usr/bin/env python3
"""Development-only, reproducible CALL2/RET2 ABI + spill stress oracle.

This script independently constructs Machine IR and expected results. It is
not used by Kru's compiler or in its production bootstrap path.
"""
import argparse
import hashlib
import random
import struct
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MACHINE = ROOT / 'compiler/prebuilt/kru-machine37.elf'

def encode(main, callee, argc=2):
    records = main + callee
    output = bytearray(b'KRMACH31' + struct.pack('<II', 2, len(records)))
    output += struct.pack('<HHBBBB', 0, len(main), 1, 0, 0, 0)
    output += struct.pack('<HHBBBB', len(main), len(callee), argc, 0, 0, 0)
    for rec in records:
        output += struct.pack('<BBBBI', *rec)
    return bytes(output)

def case(seed):
    rng = random.Random(seed)
    n = rng.randint(14, 39) # more than five GPR colors; many live across call
    low_a = rng.randint(1, 999999)
    low_b = rng.randint(1, 999999)
    shift_a = rng.randint(33, 48)
    shift_b = rng.randint(33, 48)
    a = (1 << shift_a) | low_a
    b = (1 << shift_b) | low_b
    ops = []
    constants = []
    def emit(op,d=0,x=0,y=0,imm=0):
        ops.append((op,d,x,y,imm & 0xffffffff))
    for i in range(n):
        k = rng.randint(0, 1_000_000)
        constants.append(k)
        emit(1,100+i,imm=k)
        emit(2,10+i,0,100+i)  # v10+i = argc(1) + k
    emit(1,180,imm=1)
    emit(1,181,imm=shift_a)
    emit(29,70,180,181) # 1 << shift_a
    emit(1,182,imm=low_a)
    emit(28,70,70,182)
    emit(1,183,imm=shift_b)
    emit(29,71,180,183)
    emit(1,184,imm=low_b)
    emit(28,71,71,184)
    emit(39,80,1,70,2) # CALL2 returns RAX/RDX into v80/v81
    swap = bool(rng.randrange(2))
    # The callee either forwards or swaps two independent 64-bit arguments.
    if swap:
        callee = [(38,1,0,0,0)]
    else:
        callee = [(38,0,1,0,0)]
    emit(9,90,80,71 if swap else 70)
    emit(9,91,81,70 if swap else 71)
    emit(26,92,90,91) # both results must match, all 64 bits
    emit(2,93,10,11)
    for i in range(2,n):
        emit(2,93,93,10+i)
    emit(1,200,imm=sum(constants) + n)
    emit(9,94,93,200)
    emit(26,92,92,94)
    emit(6,92)
    return encode(ops,callee), n, (a,b),swap

def main():
    p=argparse.ArgumentParser()
    p.add_argument('--machine',type=Path,default=MACHINE)
    p.add_argument('--cases',type=int,default=100)
    p.add_argument('--seed',type=int,default=1230007)
    a=p.parse_args()
    assert a.cases>0
    hashes=set()
    with tempfile.TemporaryDirectory(prefix='kru-r123-') as directory:
        elf=Path(directory)/'out.elf'
        for i in range(a.cases):
            program,n,pair,swap=case(a.seed+i)
            output=subprocess.run([str(a.machine)],input=program,capture_output=True,timeout=5)
            if output.returncode or not output.stdout.startswith(b'\x7fELF'):
                raise AssertionError(f'case {i} compile rejected: {output.returncode}, {output.stderr!r}, n={n}')
            elf.write_bytes(output.stdout)
            elf.chmod(0o700)
            result=subprocess.run([str(elf)],capture_output=True,timeout=5)
            if result.returncode!=1:
                fail=Path(directory)/f'fail-{i}.krmach'
                fail.write_bytes(program)
                raise AssertionError(f'case {i} runtime mismatch: got {result.returncode}, expected 1; n={n}, pair={pair}, swap={swap}; machine case: {fail}')
            hashes.add(hashlib.sha256(output.stdout).hexdigest())
    print(f'R123 spill / ABI oracle PASS: {a.cases} full-width two-GPR CALL2/RET2 programs, distinct ELF images {len(hashes)}, 14..39 live values')

if __name__=='__main__':
    main()
