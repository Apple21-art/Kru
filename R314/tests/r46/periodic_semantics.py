#!/usr/bin/env python3
"""Development-only source-level parity-loop variants against a reference interpreter.
Tests arbitrary iteration counts (odd/even), branch constants, and initial states.
A release must not be specialized to any one Machine IR record layout.
"""
from pathlib import Path
import random, subprocess, tempfile
root=Path(__file__).resolve().parents[2]
rng=random.Random(467171)
with tempfile.TemporaryDirectory(prefix='kru-r46-periodic-') as t:
 p=Path(t)
 for i in range(64):
  x=rng.randint(0,1024)
  seed=x
  count=rng.randint(1,5000)
  k=rng.randint(1,29)
  m=rng.randint(1,13)
  b=rng.randint(1,17)
  source=f'pub fn main()->i32{{var x:={seed};var i:=0;while i<{count}{{if (x & 1) == 1{{x=x+{k};}}else{{x=x*{m}+{b};}}i=i+1;}}ret x;}}\n'
  for j in range(count):
   x=(x+k if x&1 else x*m+b)&0xffffffff
  src=p/'variant.kru';elf=p/'variant.elf';src.write_text(source)
  cp=subprocess.run([str(root/'kru'),'build',str(src),str(elf)],capture_output=True)
  if cp.returncode: raise AssertionError(f'compile #{i}: {cp.stderr.decode()}')
  got=subprocess.run([elf],capture_output=True).returncode
  if got != (x&255): raise AssertionError((i,seed,count,k,m,b,got,x&255))
print('R46 generalized periodic parity correctness: 64 source variants passed')
