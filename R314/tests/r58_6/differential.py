#!/usr/bin/env python3
"""Optional offline R58.6 scalar differential oracle. Python is NOT a Kru compiler stage."""
import pathlib, random, subprocess, tempfile, struct, sys
root=pathlib.Path(__file__).resolve().parents[2]
rng=random.Random(586059)
def run(*args):
 p=subprocess.run(args,cwd=root,stdout=subprocess.PIPE,stderr=subprocess.PIPE)
 if p.returncode: raise RuntimeError(f'{args}: {p.returncode}: {p.stderr[:320]!r}')
 return p.stdout
count=0
with tempfile.TemporaryDirectory(prefix='kru-r586-fuzz-') as wd:
 w=pathlib.Path(wd)
 for i in range(int(sys.argv[1]) if len(sys.argv)>1 else 72):
  kind=i%3
  if kind==0:
   a=rng.randrange(2**32); b=rng.randrange(2**32);want=(a*1664525+b)&0xffffffff
   src=f'fn f(x:u32,y:u32)->u32{{ret x*1664525u32+y}} pub fn main()->i32{{let z:=f({a}u32,{b}u32);if z=={want}u32{{ret 42}}ret 1}}'
  elif kind==1:
   a=rng.randrange(-(2**63),2**63); b=rng.randrange(-(2**63),2**63);
   want=(a+b+2**63)%(2**64)-2**63
   src=f'fn f(x:i64,y:i64)->i64{{ret x+y}} pub fn main()->i32{{if f({a}i64,{b}i64)=={want}i64{{ret 42}}ret 1}}'
  else:
   a=rng.randrange(2**64); b=rng.randrange(2**64);want=(a^b)&((1<<64)-1)
   src=f'fn f(x:u64,y:u64)->u64{{ret x^y}} pub fn main()->i32{{if f({a}u64,{b}u64)=={want}u64{{ret 42}}ret 1}}'
  source=w/'p.kru';source.write_text(src+'\n')
  legacy=w/'legacy.khir'; typed=w/'typed.khir'
  run('./kru','source-hir',str(source),str(legacy))
  run('./kru','typed-hir',str(source),str(typed))
  old=legacy.read_bytes();new=typed.read_bytes()
  assert old[:8]==b'KRHIR037' and new[:8]==b'KRHIR059' and old[8:]==new[8:len(old)],f'HIR core differs at {i}'
  oldm=w/'legacy.kmach';newm=w/'typed.kmach'
  run('./kru','source-machine',str(source),str(oldm))
  run('./kru','typed-machine',str(source),str(newm))
  assert oldm.read_bytes()[:8]==b'KRMACH31' and newm.read_bytes()[:8]==b'KRMACH60' and oldm.read_bytes()[8:]==newm.read_bytes()[8:len(oldm.read_bytes())],f'Machine instruction core differs at {i}'
  elf=w/'program.elf';run('./kru','build',str(source),str(elf))
  p=subprocess.run([str(elf)],stdout=subprocess.PIPE,stderr=subprocess.PIPE)
  assert p.returncode==42,(i,p.returncode,p.stderr[:200])
  count+=1
print(f'R58.6 randomized PASS: {count} typed-vs-legacy HIR/Machine comparisons and native ELF executions with seeded i64/u64/u32 arithmetic')
