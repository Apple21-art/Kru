#!/usr/bin/env python3
"""Development-only differential oracle for R112 bounded native lowering.

Python is the external test oracle, not Kru's implementation or build path.
The generated source is always compiled by Kru's pinned machine-code compiler.
"""
from pathlib import Path
import argparse
import random
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]

def compile_and_run(source, work):
    path = work / 'case.kru'
    dest = work / 'case.elf'
    path.write_text(source)
    cmd = subprocess.run([ROOT / 'kru', 'fast-build', path, dest], cwd=ROOT,
                         stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=15)
    if cmd.returncode:
        raise AssertionError(f'Kru compile failed:\n{source}\n{cmd.stderr.decode()}')
    process = subprocess.run([dest], stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=5)
    if process.returncode or process.stdout or process.stderr:
        raise AssertionError(f'Kru miscompiled:\n{source}\nexit {process.returncode}: {process.stderr.decode()}')


def make_case(rng):
    a, b = rng.randrange(-100, 100), rng.randrange(-100, 100)
    delta = rng.randrange(-40, 40)
    mode = rng.randrange(4)
    if mode == 0:
        # Value snapshot after mutation of an initializer source.
        return f'''struct Pair{{x:i32,y:i32}}
        pub fn main()->i32 {{
            var input: i32 := {a}i32
            let pair := Pair{{y:{b}i32,x:input}}
            input = {delta}i32
            assert_equal(pair.x,{a}i32)
            assert_equal(pair.y,{b}i32)
            assert_equal(pair.x + pair.y,{a+b}i32)
            ret 0
        }}'''
    if mode == 1:
        # Both fields are runtime arithmetic expressions.
        return f'''struct Pair{{x:i32,y:i32}}
        pub fn main()->i32 {{
            var input: i32 := {a}i32
            let pair := Pair{{x:input + {b}i32,y:input - {b}i32}}
            input += {delta}i32
            assert_equal(pair.x,{a+b}i32)
            assert_equal(pair.y,{a-b}i32)
            ret 0
        }}'''
    if mode == 2:
        return f'''pub fn main()->i32 {{
            var input: i32 := {a}i32
            {{
                let first := ref input
                let second := ref input
                assert_equal(first@, {a}i32)
                assert_equal(second@ + first@, {2*a}i32)
            }}
            input += {delta}i32
            assert_equal(input,{a+delta}i32)
            ret 0
        }}'''
    return f'''struct Pair{{x:i32,y:i32}}
    fn calc(n:i32)->i32{{ret n * 3i32}}
    pub fn main()->i32{{
        let ratio := {a}i32
        let rhs := {b}i32
        let pair := Pair{{x:calc(ratio), y:calc(rhs)}}
        assert_equal(pair.x,{3*a}i32)
        assert_equal(pair.y,{3*b}i32)
        ret 0
    }}'''


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('--cases', type=int, default=200)
    parser.add_argument('--seed', type=int, default=112)
    args=parser.parse_args()
    rng=random.Random(args.seed)
    with tempfile.TemporaryDirectory(prefix='kru-r112-diff-') as directory:
        work=Path(directory)
        for i in range(args.cases):
            compile_and_run(make_case(rng),work)
    print(f'R112 DIFFERENTIAL PASS: {args.cases} deterministic reference/aggregate semantic programs (seed={args.seed})')

if __name__=='__main__':
    main()
