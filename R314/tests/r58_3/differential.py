#!/usr/bin/env python3
"""R58.3 development-only differential oracle. Not used by Kru build.
230 deterministic source programs exercise u32 operators through ./kru build.
"""
from pathlib import Path
import random, subprocess, tempfile
root=Path(__file__).resolve().parents[2]
rng=random.Random(5832026)
ops=['+','-','*','/','%','&','|','^','<<','>>','<','>','<=','>=','==','!=']
mask=(1<<32)-1
with tempfile.TemporaryDirectory(prefix='kru-r583-diff-') as tmp:
 work=Path(tmp); source=work/'case.kru';exe=work/'case.elf'
 for i in range(230):
  op=ops[i%len(ops)]
  a=rng.choice([0,1,2,31,32,42,127,255,65535,65536,2147483647,2147483648,4294967295,rng.getrandbits(32)])
  b=rng.choice([0,1,2,3,7,16,31,32,42,255,2147483648,4294967295,rng.getrandbits(32)])
  if op in ('/','%') and b==0:b=1
  if op in ('<<','>>'):b%=32
  oracle={'+':lambda:(a+b)&mask,'-':lambda:(a-b)&mask,'*':lambda:(a*b)&mask,'/':lambda:a//b,'%':lambda:a%b,'&':lambda:a&b,'|':lambda:a|b,'^':lambda:a^b,'<<':lambda:(a<<b)&mask,'>>':lambda:a>>b,'<':lambda:int(a<b),'>':lambda:int(a>b),'<=':lambda:int(a<=b),'>=':lambda:int(a>=b),'==':lambda:int(a==b),'!=':lambda:int(a!=b)}[op]()
  text=f'pub fn main()->i32{{let a:={a}u32;let b:={b}u32;let c:=a {op} b;if c=={oracle}u32{{ret 42}}ret 1}}\n'
  source.write_text(text)
  p=subprocess.run([str(root/'kru'),'build',str(source),str(exe)],cwd=root,capture_output=True)
  assert p.returncode==0,(i,text,p.stderr.decode())
  p=subprocess.run([str(exe)],capture_output=True)
  assert p.returncode==42,(i,text,p.returncode,p.stderr.decode())
 print('R58.3 differential PASS: 230 seeded u32 cases (native CLI + execution); Python used only as an oracle')
