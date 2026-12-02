#!/usr/bin/env python3
"""External test driver only; generates randomized pure Kru programs."""
import argparse, random, subprocess, tempfile
from pathlib import Path
root=Path(__file__).resolve().parents[2]
p=argparse.ArgumentParser();p.add_argument('--seed',type=int,default=1147);p.add_argument('--cases',type=int,default=150);a=p.parse_args()
r=random.Random(a.seed)
types=['i32','u32','i64','u64']
def val(t):
    return {'i32':lambda:r.randrange(-2147483648,2147483648),'u32':lambda:r.getrandbits(32),'i64':lambda:r.randrange(-(1<<63),(1<<63)),'u64':lambda:r.getrandbits(64)}[t]()
def lit(v,t):return str(v)+{'i32':'','u32':'u32','i64':'i64','u64':'u64'}[t]
with tempfile.TemporaryDirectory(prefix='kru-r114-abi-diff-') as d:
    src=Path(d)/'case.kru'; exe=Path(d)/'case.elf'
    for i in range(a.cases):
        t=r.choice(types); value=val(t)
        # Each generated case checks a full-width value, not an exit-code byte.
        body=f'''struct W{{v:{t}}}
fn invoke(w:W)->{t}{{let cloned:W:=w;ret cloned.v}}
pub fn main()->i32{{let arg:W:=W{{v:{lit(value,t)}}};assert_equal(invoke(arg),{lit(value,t)});ret 0}}
'''
        src.write_text(body)
        build=subprocess.run([str(root/'kru'),'fast-build',str(src),str(exe)],capture_output=True)
        if build.returncode:raise SystemExit(f'ABI generated case {i} failed to build: {build.stderr.decode(errors="replace")}\n{body}')
        run=subprocess.run([str(exe)],capture_output=True)
        if run.returncode or run.stdout or run.stderr:raise SystemExit(f'ABI generated case {i} miscompiled: {run.returncode}, {run.stderr!r}\n{body}')
print(f'R114 ABI differential PASS: {a.cases} randomized one-field wrapper calls, seed {a.seed}')
