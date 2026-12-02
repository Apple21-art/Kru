#!/usr/bin/env python3
"""Host-only randomized full-width oracle for native SysV all-or-stack ABI.

Python generates source + asserts and launches the already-native Kru compiler.
It does not implement Kru's compilation or runtime.
"""
import argparse
import os
import random
import subprocess
import tempfile
from pathlib import Path

root=Path(__file__).resolve().parents[2]
p=argparse.ArgumentParser()
p.add_argument('--seed', type=int,default=1180)
p.add_argument('--cases',type=int,default=120)
a=p.parse_args()
rng=random.Random(a.seed)
with tempfile.TemporaryDirectory(prefix='kru-r118-diff-') as temp:
    source=Path(temp)/'case.kru'
    out=Path(temp)/'case.elf'
    for case in range(a.cases):
        n=rng.randint(5,10)
        types=rng.choices(('i64','u64'),k=2)
        def sample(t):
            if t=='i64':
                return rng.choice([-(1<<63)+1, (1<<63)-1, -1, 0, 1, rng.randint(-(1<<63)+1,(1<<63)-1)])
            return rng.choice([0,1,(1<<63)+1,(1<<64)-1,rng.getrandbits(64)])
        x,y=(sample(t) for t in types)
        sig=', '.join(f'p{i}:i64' for i in range(n))
        values=', '.join(f'{rng.randint(-1000000,1000000)}i64' for _ in range(n))
        args=sig+', pair:Pair'
        source.write_text(f'''struct Pair {{ first:{types[0]}, second:{types[1]} }}
fn left({args})->{types[0]}{{ret pair.first}}
fn right({args})->{types[1]}{{ret pair.second}}
pub fn main()->i32{{
 let p:=Pair{{first:{x}{types[0]},second:{y}{types[1]}}}
 assert_equal(left({values},p),{x}{types[0]})
 assert_equal(right({values},p),{y}{types[1]})
 ret 0
}}
''')
        proc=subprocess.run([str(root/'kru'),'fast-build',str(source),str(out)],env={'PATH':'/nonexistent'},capture_output=True)
        if proc.returncode:
            raise AssertionError(f'case {case}: compilation failed: {proc.stderr.decode()}\n{source.read_text()}')
        result=subprocess.run([str(out)],capture_output=True)
        if result.returncode:
            raise AssertionError(f'case {case}: runtime failed: {result.returncode} {result.stderr!r}\n{source.read_text()}')
print(f'R118 randomized ABI oracle PASS: {a.cases} cases, seed={a.seed}')
