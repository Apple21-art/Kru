#!/usr/bin/env python3
"""External development-only differential oracle. Kru compiler uses neither Python nor C."""
import argparse
import random
import subprocess
import tempfile
from pathlib import Path

ROOT=Path(__file__).resolve().parents[2]
parser=argparse.ArgumentParser()
parser.add_argument('--seed',type=int,default=113)
parser.add_argument('--cases',type=int,default=200)
args=parser.parse_args()
rng=random.Random(args.seed)

def lit(x,t):
    return str(x)+{'i32':'','u32':'u32','i64':'i64','u64':'u64'}[t]

with tempfile.TemporaryDirectory(prefix='kru-r113-differential-') as directory:
    wd=Path(directory)
    for i in range(args.cases):
        cols=[('a','i64',rng.randint(-(1<<56),(1<<56)-1)),
              ('b','u64',rng.getrandbits(64)),
              ('c','i32',rng.randint(-(1<<30),(1<<30)-1)),
              ('d','u32',rng.getrandbits(32))]
        rng.shuffle(cols)
        decl=','.join(f'{k}:{t}' for k,t,_ in cols)
        constructors=cols.copy()
        rng.shuffle(constructors)
        initializer=','.join(f'{k}:{lit(v,t)}' for k,t,v in constructors)
        checks=[]
        before=[]
        after=[]
        mutation=[]
        for k,t,v in cols:
            before.append(f'{k}:row.{k}')
            checks.append(f'assert_equal(before.{k},{lit(v,t)});')
            checks.append(f'assert_equal(row.{k},{lit(v,t)});')
            checks.append(f'{{let r{k}:=ref row.{k};assert_equal(r{k}@,{lit(v,t)});}}')
            if t=='u64': newval=rng.getrandbits(64)
            elif t=='u32': newval=rng.getrandbits(32)
            elif t=='i64': newval=rng.randint(-(1<<56),(1<<56)-1)
            else: newval=rng.randint(-(1<<30),(1<<30)-1)
            mutation.append(f'row.{k}={lit(newval,t)};')
            after.append(f'assert_equal(row.{k},{lit(newval,t)});')
        src=(f'struct Sample{{{decl}}} pub fn main()->i32{{var row:=Sample{{{initializer}}};'
             f'let before:=Sample{{{ ",".join(before) }}};'
             + ' '.join(checks + mutation + after) + 'ret 0}\n')
        source=wd/'check.kru'; source.write_text(src)
        target=wd/'check.elf'
        build=subprocess.run([str(ROOT/'kru'),'fast-build',str(source),str(target)],capture_output=True)
        if build.returncode:raise SystemExit(f'FAIL case {i} build: {src}: {build.stderr.decode(errors="replace")}')
        run=subprocess.run([str(target)],capture_output=True)
        if run.returncode or run.stdout or run.stderr:
            raise SystemExit(f'FAIL case {i} run: {src}; code={run.returncode}; stderr={run.stderr!r}')
print(f'R113 differential PASS: {args.cases} deterministic mixed-width aggregate/field-borrow programs; seed={args.seed}')
