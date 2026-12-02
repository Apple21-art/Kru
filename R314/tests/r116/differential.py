#!/usr/bin/env python3
"""Development-only randomized independent oracle for nested wrapper ABI.
   The Kru implementation is only its pinned native machine-code stages.
"""
import argparse, os, random, subprocess, tempfile
from pathlib import Path
root=Path(__file__).resolve().parents[2]
p=argparse.ArgumentParser()
p.add_argument('--seed',type=int,default=1160)
p.add_argument('--cases',type=int,default=200)
args=p.parse_args()
rng=random.Random(args.seed)
types={'i32':(-(1<<31),(1<<31)-1),'u32':(0,(1<<32)-1),'i64':(-(1<<63),(1<<63)-1),'u64':(0,(1<<64)-1)}
values=[]
for ty,(low,high) in types.items():
 values.extend((ty,v) for v in (low,high,0,1,high//2))
for _ in range(args.cases):
 ty=rng.choice(list(types))
 low,high=types[ty]
 val=rng.choice([low,high,0,1,high//2,rng.randint(low,high)])
 values.append((ty,val))
with tempfile.TemporaryDirectory(prefix='kru-r116-diff-') as tmp:
 src=Path(tmp)/'case.kru'
 out=Path(tmp)/'case.elf'
 for i,(ty,val) in enumerate(values):
  literal=str(val)+ty
  decl=f'struct Wrapped {{ word: {ty} }}'
  mk=f'fn make() -> Wrapped {{ let x := Wrapped {{ word: {literal} }}; ret x }}'
  relay=f'fn relay(v: Wrapped) -> Wrapped {{ ret v }}'
  obs=f'fn observe(v: Wrapped) -> {ty} {{ ret v.word }}'
  # Both entrypoint orders are checked: the compiler swaps main's descriptor.
  if i%3==0:
   body=f'assert_equal(observe(relay(make())), {literal})'
  elif i%3==1:
   body=f'assert_equal(make().word, {literal})'
  else:
   body=f'assert_equal(observe(make()), {literal})'
  main=f'pub fn main() -> i32 {{ {body}; ret 0 }}'
  funcs=[mk, relay, obs, main]
  if i%2: funcs=funcs[-1:]+funcs[:-1]
  src.write_text(decl+'\n'+'\n'.join(funcs)+'\n')
  done=subprocess.run([str(root/'kru'),'fast-build',str(src),str(out)],capture_output=True,cwd=root,env={'PATH':'/nonexistent'})
  if done.returncode:
   raise RuntimeError(f'case {i} failed to compile {ty} {val}: {done.stderr.decode()}\n{src.read_text()}')
  result=subprocess.run([str(out)],capture_output=True)
  if result.returncode:
   raise RuntimeError(f'case {i} wrong result {ty} {val}: {result.returncode} {result.stderr!r}\n{src.read_text()}')
print(f'R116 DIFFERENTIAL PASS: {len(values)} full-width cases seed={args.seed}; four integer widths, nested calls, explicit projection, main permutation')
