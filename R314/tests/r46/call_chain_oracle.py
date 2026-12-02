#!/usr/bin/env python3
"""Development-only, independent cross-backend differential for R46.

No Python participates in Kru's bootstrap, build, or installed compiler.
Fuzzes the Machine IR calling conventions, mutable COPY aliases, multiple
nested wrappers, signed constants, 32/64-bit arithmetic and i32 truncation.
"""
from pathlib import Path
import argparse, random, struct, subprocess, tempfile

root = Path(__file__).resolve().parents[2]
p = argparse.ArgumentParser()
p.add_argument('--old', type=Path, required=True)
p.add_argument('--new', type=Path, required=True)
p.add_argument('--count', type=int, default=300)
a = p.parse_args()
rng = random.Random(460164)

def ins(op, dst=0, x=0, y=0, imm=0):
    return struct.pack('<BBBBI', op, dst, x, y, imm & 0xffffffff)

def make_program(z, q, factor, delta, offset, second):
    # main(argc) calls wrapper1 with a constant seed; wrapper1 calls the
    # arithmetic leaf and then optionally another wrapper. Aliasing/reuse of
    # virtual names exercises conservative fast-path rejection as needed.
    main = [ins(1, 1, imm=z), ins(5, 2, 1, 1, 1), ins(6, 2)]
    wrapper = [ins(11, 1, 0), ins(11, 5, 1), ins(5, 2, 2, 5, 1),
               ins(1, 3, imm=q), ins(15, 4, 2, 3)]
    if second:
        wrapper.extend([ins(11, 7, 4), ins(5, 8, 3, 7, 1), ins(6, 8)])
    else:
        wrapper.append(ins(6, 4))
    leaf = [ins(1, 5, imm=0), ins(1, 1, imm=factor), ins(4, 2, 0, 1),
            ins(15, 2, 2, 5), ins(1, 3, imm=delta), ins(15, 4, 2, 3), ins(6, 4)]
    last = [ins(11, 1, 0), ins(1, 3, imm=offset), ins(15, 4, 1, 3), ins(6, 4)] if second else []
    funcs = [main, wrapper, leaf] + ([last] if second else [])
    out = b'KRMACH31' + struct.pack('<II', len(funcs), sum(map(len, funcs)))
    start = 0
    for i, f in enumerate(funcs):
        out += struct.pack('<HHB3x', start, len(f), 1 if i else 0)
        start += len(f)
    out += b''.join(b''.join(f) for f in funcs)
    expected = (z*factor + delta + q + (offset if second else 0)) & 0xff
    return out, expected

with tempfile.TemporaryDirectory(prefix='kru-r46-oracle-') as t:
    t = Path(t)
    for case in range(a.count):
        z = rng.randint(-100000,100000)
        q = rng.randint(-1000,1000)
        factor = rng.choice([0,1,2,3,5,9,11,-1,-3,-9,32767])
        delta = rng.randint(-1000,1000)
        offset = rng.randint(-1000,1000)
        second = rng.randint(0,1)
        wire, expected = make_program(z,q,factor,delta,offset,second)
        got=[]
        for label,compiler in [('R45',a.old),('R46',a.new)]:
            exe=t/f'{label}.elf'
            proc=subprocess.run([compiler],input=wire,capture_output=True)
            if proc.returncode:
                raise AssertionError(f'{label} compilation case {case}: {proc.returncode} {proc.stderr!r}')
            exe.write_bytes(proc.stdout); exe.chmod(0o755)
            rc=subprocess.run([exe],capture_output=True).returncode
            if rc != expected:
                raise AssertionError(f'{label} execution case {case}: {rc} != {expected}')
            got.append(rc)
        assert len(set(got))==1
print(f'R46 source-independent nested-call differential: {a.count} cases, R45=R46=oracle')
