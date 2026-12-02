#!/usr/bin/env python3
"""Offline R58.5 differential test, not part of native build or bootstrap.

Generates function-heavy programs above the historical 255-record ceiling.
Uses Python only as a reproducible oracle/test driver; compilation stays in
Kru's pinned x86-64 native stages.
"""
from pathlib import Path
from random import Random
from subprocess import run
from tempfile import TemporaryDirectory
import struct

ROOT = Path(__file__).resolve().parents[2]
RNG = Random(0x5850511)
with TemporaryDirectory(prefix='kru-r585-') as folder:
    path = Path(folder)
    src, hir, elf = (path / 'case.kru', path / 'case.khir', path / 'case.elf')
    for n in range(64):
        complex_case = (n % 2 == 1)
        k = RNG.choice([3,4,5] if complex_case else [4,5,6])
        special = RNG.randrange(1,32)
        initial, steps, extra = (RNG.randrange(1, 120), RNG.randrange(1, 8), RNG.randrange(1, 120))
        funcs = []
        for i in range(1,32):
            if complex_case and i == special:
                funcs.append(f'fn f{i}(a:i64,n:u32,b:i32)->i64{{var v:=a;var j:=0u32;'
                             'while j<n{v+=1i64;j+=1u32}ret v+cast<i64>(b)}')
            else:
                locals_ = ''.join(f'let x{j}:i32:={j};' for j in range(k))
                funcs.append(f'fn f{i}()->i32{{{locals_}ret {i}}}')
        if complex_case:
            main = (f'pub fn main()->i32{{'
                    f'let r:=f{special}({initial}i64,{steps}u32,{extra}i32);'
                    f'ret cast<i32>(r%251i64)}}')
            expected = (initial+steps+extra)%251
        else:
            main = f'pub fn main()->i32{{ret {n%220}}}'
            expected = n%220
        funcs.insert(RNG.randrange(0,32), main)
        src.write_text('\n'.join(funcs)+'\n')
        r = run(['./kru','source-hir',str(src),str(hir)], cwd=ROOT, capture_output=True)
        if r.returncode:
            raise AssertionError(f'case {n}: HIR compile failed: {r.stderr.decode()}')
        node_count = struct.unpack_from('<I',hir.read_bytes(),12)[0]
        if node_count <=255 or node_count >511:
            raise AssertionError(f'case {n}: outside extended record range: {node_count}')
        r = run(['./kru','build',str(src),str(elf)], cwd=ROOT, capture_output=True)
        if r.returncode:
            raise AssertionError(f'case {n} ({node_count} records): {r.stderr.decode()}')
        r = run([str(elf)], capture_output=True)
        if r.returncode != expected:
            raise AssertionError(f'case {n}: expected {expected}, got {r.returncode}')
print('R58.5 randomized differential PASS: 64 native CLI programs with >255 HIR records')
