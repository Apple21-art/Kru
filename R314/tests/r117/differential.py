#!/usr/bin/env python3
"""External test oracle only; no role in Kru's compiler or native runtime."""
import argparse, os, random, subprocess, tempfile
from pathlib import Path
root=Path(__file__).resolve().parents[2]
p=argparse.ArgumentParser();p.add_argument('--seed',type=int,default=1170);p.add_argument('--cases',type=int,default=160)
a=p.parse_args();rng=random.Random(a.seed)
with tempfile.TemporaryDirectory(prefix='kru-r117-diff-') as d:
 src=Path(d)/'case.kru'; elf=Path(d)/'case.elf'
 for i in range(a.cases):
  t1,t2=rng.choices(('i64','u64'),k=2)
  def sample(t):
   if t=='i64': return rng.choice([-(1<<63)+1, (1<<63)-1, 0, 1, -1, rng.randint(-(1<<63)+1,(1<<63)-1)])
   return rng.choice([(1<<64)-1,(1<<63)+1,0,1,rng.getrandbits(64)])
  x=sample(t1);y=sample(t2)
  tleft='i64' if t1=='i64' else 'u64'; tright='i64' if t2=='i64' else 'u64'
  program=f'''struct Pair {{ a: {tleft}, b: {tright} }}
fn a(p:Pair)->{tleft} {{ ret p.a }}
fn b(p:Pair)->{tright} {{ ret p.b }}
fn sum(a0:i64, p:Pair, tail:i64)->i64 {{ ret a0+tail }}
pub fn main()->i32 {{
 let p:=Pair{{ a:{x}{tleft}, b:{y}{tright} }}
 assert_equal(a(p),{x}{tleft})
 assert_equal(b(p),{y}{tright})
 assert_equal(sum(19i64,p,23i64),42i64)
 ret 0
}}
'''
  src.write_text(program)
  r=subprocess.run([str(root/'kru'),'fast-build',str(src),str(elf)],env={'PATH':'/nonexistent'},capture_output=True)
  if r.returncode: raise AssertionError(f'case {i} compile failed: {r.stderr.decode()}\n{program}')
  r=subprocess.run([str(elf)],capture_output=True)
  if r.returncode: raise AssertionError(f'case {i} incorrect: {r.returncode} {r.stderr!r}\n{program}')
print(f'R117 DIFFERENTIAL PASS: {a.cases} mixed i64/u64 pair ABI cases, seed={a.seed}')
