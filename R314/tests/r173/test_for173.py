#!/usr/bin/env python3
"""R173 compiled range-for source/ELF semantic and negative tests."""
from pathlib import Path
import os, subprocess, tempfile

ROOT=Path(__file__).resolve().parents[2]
KRU=ROOT/'kru'
ENV={**os.environ,'PATH':'/nonexistent'}
CASES=[
 ('sum', 'fn main()->i32 {var s:=0; for i in 0..10 {s+=i;} ret s}', 45),
 ('continue', 'fn main()->i32 {var s:=0; for i in 0..10 {if i==3 {continue;} s+=i;} ret s}', 42),
 ('break', 'fn main()->i32 {var s:=0; for i in 0..10 {if i==5 {break;} s+=i;} ret s}', 10),
 ('empty equal', 'fn main()->i32 {var s:=21; for i in 5..5 {s=0;} ret s}', 21),
 ('empty reverse', 'fn main()->i32 {var s:=21; for i in 8..3 {s=0;} ret s}', 21),
 ('negative bounds', 'fn main()->i32 {var s:=0; for i in -3..3 {s+=i;} ret s+8}', 5),
 ('nested', 'fn main()->i32 {var s:=0; for i in 0..3 {for j in 0..4 {s+=i+j;}} ret s}', 30),
 ('nested break only inner', 'fn main()->i32 {var s:=0; for i in 0..3 {for j in 0..5 {if j==2 {break;} s+=1;}} ret s}', 6),
 ('nested continue only inner', 'fn main()->i32 {var s:=0; for i in 0..3 {for j in 0..4 {if j==2 {continue;} s+=1;}} ret s}', 9),
 ('nested continue outer', 'fn main()->i32 {var s:=0; for i in 0..4 {for j in 0..2 {s+=j;} if i==1 {continue;} s+=i;} ret s}', 9),
 ('while within for', 'fn main()->i32 {var s:=0; for i in 0..4 {var j:=0; while j<3 {j+=1; if j==2 {continue;} s+=1;}} ret s}', 8),
 ('for within while', 'fn main()->i32 {var s:=0; var j:=0; while j<3 {for i in 0..4 {s+=i;} j+=1;} ret s}', 18),
 ('outer binding restored', 'fn main()->i32 {let i:=8; var s:=0; for i in 0..3 {s+=i;} ret s+i}', 11),
 ('end snapshot', 'fn main()->i32 {var end:=5; var s:=0; for i in 0..end {end=0; s+=1;} ret s}', 5),
 ('start snapshot', 'fn main()->i32 {var start:=3; var s:=0; for i in start..5 {start=0; s+=1;} ret s}', 2),
 ('dynamic end', 'fn sum(n:i32)->i32 {var s:=0; for i in 0..n {s+=i;} ret s} fn main()->i32 {ret sum(5)}', 10),
 ('typed u32', 'fn main()->i32 {var s:=0; for i in 0u32..5u32 {s+=cast<i32>(i);} ret s}', 10),
 ('typed i64', 'fn main()->i32 {var s:=0; for i in -3i64..3i64 {s+=cast<i32>(i);} ret s+8}', 5),
 ('typed u64', 'fn main()->i32 {var s:=0; for i in 0u64..5u64 {s+=cast<i32>(i);} ret s}', 10),
 ('shadowed two loops', 'fn main()->i32 {var s:=0; for i in 0..4 {s+=i;} for i in 0..3 {s+=i;} ret s}', 9),
 ('multi continue', 'fn main()->i32 {var s:=0; for i in 0..10 {if i==2 {continue;} if i==4 {continue;} if i==7 {break;} s+=1;} ret s}', 5),
 ('nested if', 'fn main()->i32 {var s:=0; for i in 0..6 {if i>2 {if i<5 {continue;}} s+=i;} ret s}', 8),
 ('whitespace', 'fn main()->i32 {var s:=0; for i in 1 .. 5 {s+=1;} ret s}', 4),
 ('zero implicit function', 'fn main() {for i in 0..2 {let j:=i;}}', 0),
]
BAD=[
 ('immutable iterator', 'fn main()->i32 {for i in 0..4 {i=2;} ret 0}'),
 ('width mismatch', 'fn main()->i32 {for i in 0..4u64 {} ret 0}'),
 ('missing in', 'fn main()->i32 {for i of 0..4 {} ret 0}'),
 ('missing right dot', 'fn main()->i32 {for i in 0.4 {} ret 0}'),
 ('missing body', 'fn main()->i32 {for i in 0..4 ret 0}'),
 ('iterator escapes scope', 'fn main()->i32 {for i in 0..4 {} ret i}'),
 ('continue outside', 'fn main()->i32 {for i in 0..4 {} continue; ret 0}'),
]

def main():
 checks=0
 with tempfile.TemporaryDirectory(prefix='r173-for-') as td:
  src=Path(td)/'case.kru'; out=Path(td)/'out'
  for name,code,expected in CASES:
   src.write_text(code)
   binaries=[]
   for command in ('build','fast-build'):
    r=subprocess.run([str(KRU),command,str(src),str(out)],env=ENV,capture_output=True,timeout=15)
    assert r.returncode==0,(name,command,r.stderr)
    v=subprocess.run([str(out)],capture_output=True,timeout=5)
    assert v.returncode==expected,(name,command,expected,v.returncode,v.stderr)
    binaries.append(out.read_bytes());checks+=1
   assert binaries[0]==binaries[1],(name,'byte identity');checks+=1
  for name,code in BAD:
   src.write_text(code)
   for command in ('build','fast-build'):
    r=subprocess.run([str(KRU),command,str(src),str(out)],env=ENV,capture_output=True,timeout=15)
    assert r.returncode!=0,(name,command,'unexpected success')
    checks+=1
 print(f'PASS {checks} source/executable/negative range-for checks')

if __name__=='__main__':main()
