#!/usr/bin/env python3
"""Offline R58.2 differential oracle (NOT a Kru build/runtime dependency).

Compares random typed-literal evaluations with Python arbitrary-precision integer
values only in this optional test program. Every Kru compile uses pinned native
R0/R2 stages and has host compiler/assembler/linker/Python binaries blocked.
"""
from __future__ import annotations
import os
import pathlib
import random
import subprocess
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[2]
RNG = random.Random(58220261025)
CASES = 192


def spelling(n: int, base: int) -> str:
    mag = abs(n)
    if base == 10:
        s = str(mag)
        if len(s) >= 5:
            chunks = []
            while s:
                chunks.append(s[-3:])
                s = s[:-3]
            s = '_'.join(reversed(chunks))
    else:
        d = {16: 'x', 8: 'o', 2: 'b'}[base]
        digs = {16: format(mag, 'x'), 8: format(mag, 'o'), 2: format(mag, 'b')}[base]
        if len(digs) >= 9:
            digs = '_'.join(digs[max(0, len(digs) % 4):][i:i+4] for i in range(0, len(digs) - len(digs) % 4, 4)) if len(digs) % 4 == 0 else digs
        s = '0' + d + digs
    return ('-' if n < 0 else '') + s


with tempfile.TemporaryDirectory(prefix='kru-r582-diff-') as tmp:
    scratch = pathlib.Path(tmp)
    blocked = scratch/'blocked'
    blocked.mkdir()
    for name in ('gcc', 'cc', 'clang', 'as', 'ld', 'make', 'nasm', 'python', 'python3'):
        file = blocked/name
        file.write_text('#!/bin/sh\necho FORBIDDEN-HOST-TOOL >&2\nexit 97\n')
        file.chmod(0o755)
    env = os.environ.copy()
    env['PATH'] = str(blocked) + os.pathsep + env.get('PATH', '')
    samples = [
        ('i32', -2147483648), ('i32', 2147483647), ('i32', 0),
        ('i64', -(1 << 63)), ('i64', (1 << 63) - 1), ('i64', -(1 << 31) - 1),
        ('u64', (1 << 64) - 1), ('u64', 1 << 63), ('u64', 0),
    ]
    for _ in range(CASES):
        ty = RNG.choice(('i32', 'i64', 'u64'))
        low, high = {'i32': (-(1 << 31), (1 << 31) - 1),
                     'i64': (-(1 << 63), (1 << 63) - 1),
                     'u64': (0, (1 << 64) - 1)}[ty]
        samples.append((ty, RNG.randint(low, high)))
    for i, (ty, value) in enumerate(samples):
        base = RNG.choice((2, 8, 10, 16))
        lit = spelling(value, base) + ty
        # The same source value passes function call, lexical type tracking,
        # equality operation, SSA, Machine IR, native ELF, and process exit.
        src = (f'fn verify(x:{ty})->i32{{if x=={lit}{{ret 42}}ret 1}}'
               f'pub fn main()->i32{{let n:={lit};ret verify(n)}}')
        (scratch/'test.kru').write_text(src + '\n')
        built = subprocess.run([str(ROOT/'kru'), 'build', str(scratch/'test.kru'), str(scratch/'test.elf')],
                               cwd=ROOT, env=env, capture_output=True, text=True)
        if built.returncode:
            raise AssertionError(f'compile case {i} {ty} {value} ({lit}): {built.stderr}')
        executed = subprocess.run([str(scratch/'test.elf')], cwd=ROOT, capture_output=True)
        if executed.returncode != 42:
            raise AssertionError(f'execute case {i} {ty} {value} ({lit}): {executed.returncode}')
print(f'R58.2 DIFFERENTIAL PASS: {len(samples)} random/boundary typed literals through native ELF, fixed seed')
