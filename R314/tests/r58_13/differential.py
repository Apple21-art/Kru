#!/usr/bin/env python3
"""Offline test oracle for signed compile-time evaluation.
Not used by Kru's normal compiler or R0/R2 bootstrap.
"""
import os
import pathlib
import random
import subprocess
import tempfile
import sys

MIN, MAX = -(1<<63), (1<<63)-1
rng = random.Random(5813)
CASES = int(sys.argv[1]) if len(sys.argv)>1 else 128
ops=['+','-','*','/','%','&','|','^','<<','>>']

def expectation(a, b, op):
    if op=='+': return a+b
    if op=='-': return a-b
    if op=='*': return a*b
    if op=='/':
        if b==0:return None
        v=abs(a)//abs(b)
        return -v if (a<0) != (b<0) else v
    if op=='%':
        if b==0:return None
        q=expectation(a,b,'/')
        return a-q*b
    if op=='&': return a&b
    if op=='|': return a|b
    if op=='^': return a^b
    if op=='<<':
        if a<0 or not 0<=b<64: return None
        return a<<b
    if op=='>>':
        if not 0<=b<64: return None
        return a>>b
    raise AssertionError(op)

root=pathlib.Path(__file__).resolve().parents[2]
passes=rejects=0
with tempfile.TemporaryDirectory(prefix='kru-r5813-differential-') as wd:
    wd=pathlib.Path(wd)
    for i in range(CASES):
        op=ops[i%len(ops)]
        a=rng.choice([rng.randint(-1_000_000, 1_000_000),rng.randint(-1000,1000),MIN,MAX,0,-1,1])
        if op in ('<<','>>'): b=rng.randint(0,63)
        else: b=rng.choice([rng.randint(-1000,1000), rng.randint(-100000,100000),0,-1,1])
        result=expectation(a,b,op)
        if result is not None and not MIN<=result<=MAX: result=None
        # Literal -MIN is legal; signed min/ -1 is rejected by the evaluator.
        src=(f'const A:i64:=comptime{{{a}}} '
             f'const V:i64:=comptime{{A {op} ({b})}} '
             f'pub fn main()->i32{{if V=={result if result is not None else 0}i64{{ret 42}} ret 1}}\n')
        (wd/'input.kru').write_text(src)
        (wd/'output.elf').write_bytes(b'KEEP')
        proc=subprocess.run([str(root/'kru'),'build',str(wd/'input.kru'),str(wd/'output.elf')],cwd=root,capture_output=True)
        if result is None:
            if proc.returncode==0 or (wd/'output.elf').read_bytes()!=b'KEEP':
                raise AssertionError(f'case {i} invalid was accepted or output changed: {src!r}')
            rejects+=1
        else:
            if proc.returncode:
                raise AssertionError(f'case {i} failed to compile: {src!r}: {proc.stderr.decode(errors="replace")}')
            exe=subprocess.run([str(wd/'output.elf')])
            if exe.returncode!=42:
                raise AssertionError(f'case {i} result mismatch {exe.returncode}: {src!r}')
            passes+=1
print(f'R58.13 differential PASS: {passes} valid native programs; {rejects} signed-overflow/trap rejections; seeded={5813}')
