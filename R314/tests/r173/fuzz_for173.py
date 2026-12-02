#!/usr/bin/env python3
"""Deterministic end-to-end differential corpus for R173 range-for."""
from pathlib import Path
import os,random,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[2]
KRU=ROOT/'kru'
ENV={**os.environ,'PATH':'/nonexistent'}

def main():
 rng=random.Random(173)
 with tempfile.TemporaryDirectory(prefix='r173-fuzz-') as td:
  src=Path(td)/'test.kru';out=Path(td)/'test.elf'
  count=0
  for case in range(180):
   a=rng.randint(-10,10);b=rng.randint(-10,10)
   skip=rng.randint(-10,10);brk=rng.randint(-10,10)
   factor=rng.randint(-7,7);mutate=rng.randint(-10,10)
   code=(f'fn main()->i32 {{ var acc:=0; var bound: i32 = {b}; '
         f'for i in {a}..bound {{ '
         f'if i == {skip} {{continue;}} '
         f'if i == {brk} {{break;}} '
         f'acc += i * {factor}; bound = {mutate}; '
         f'}} ret acc }}')
   expected=0
   for i in range(a,b):
    if i==skip:continue
    if i==brk:break
    expected+=i*factor
   src.write_text(code)
   binaries=[]
   for command in ('build','fast-build'):
    p=subprocess.run([str(KRU),command,str(src),str(out)],cwd=ROOT,env=ENV,capture_output=True,timeout=15)
    assert p.returncode==0,(case,command,p.stderr.decode(),code)
    p=subprocess.run([str(out)],capture_output=True,timeout=5)
    assert p.returncode==expected%256,(case,command,expected,p.returncode,code)
    binaries.append(out.read_bytes());count+=1
   assert binaries[0]==binaries[1],(case,'build paths diverged')
 print('PASS',count,'deterministic differential ELF executions (180 source cases)')

if __name__=='__main__':main()
