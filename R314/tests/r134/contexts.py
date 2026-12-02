#!/usr/bin/env python3
"""Reciprocal results live across recursive calls, branches and register pressure;
mutable denominators and observable traps must retain original semantics.
"""
import argparse,json,os,random,subprocess,tempfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
def signed(x):return ((x+(1<<31))&0xffffffff)-(1<<31)
def q(x,d):return (abs(x)//abs(d))*(-1 if (x<0)!=(d<0) else 1)
def run(cmd,env=None):return subprocess.run(cmd,capture_output=True,timeout=10,env=env)
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--output',type=Path);a=ap.parse_args();checks=0;cases=0;r=random.Random(134)
 with tempfile.TemporaryDirectory(prefix='kru-r134-context-') as td:
  d=Path(td);src=d/'case.kru';out=d/'case.elf'
  def check(code,status=0):
   nonlocal checks,cases
   src.write_text(code);cases+=1;direct=None
   for mode,extra in [('fast-build',{}),('fast-build',{'KRU_FUSED':'0'}),('build',{})]:
    p=run([ROOT/'kru',mode,src,out],os.environ|extra);assert p.returncode==0,(mode,p.stderr,code)
    image=out.read_bytes()
    if mode=='fast-build':
     if direct is None:direct=image
     else:assert direct==image,'fused/unfused code mismatch'
    p=run([out]);assert p.returncode==status,(mode,p.returncode,status,p.stderr,code)
    if status==101:assert p.stderr.startswith(b'kru:') and p.stderr.count(b'kru:')==1,p.stderr
    checks+=1
  for i in range(48):
   den=([3,-7,10,-31,127,-65537,2147483647,-2147483647][i%8]);x=([-(1<<31),(1<<31)-1,-den,den,0,-1]+[r.randrange(-(1<<31),1<<31) for _ in range(2)])[i%8]
   vals=[signed(x^((j+1)*1234567)) for j in range(18)];y=q(x,den);y=y-q(y,11)*11;want=signed(y+26+sum(vals))
   locals=''.join(f'let a{j}:=x^{(j+1)*1234567}i32;' for j in range(18))
   total='y+z+'+'+'.join(f'a{j}' for j in range(18))
   code=f'fn twist(n:i32)->i32{{if n<=0{{ret 17}}ret twist(n-1)+3}} fn calc(x:i32)->i32{{{locals}var y:=x;var i:=0;while i<2{{if i==0{{y=y/{den}i32}}else{{y=y%11i32}}i+=1}}let z:=twist(3);ret {total}}} pub fn main()->i32{{assert_equal(calc({x}i32),{want}i32);ret 0}}'
   check(code)
  # The divisor's first definition is not an immutable proof in a loop.
  for x in (-(1<<31),-123456789,0,123456789,(1<<31)-1):
   want=q(q(x,5),7)
   check(f'fn f(x:i32,d:i32)->i32{{var den:=d;var y:=x;var i:=0;while i<2{{den+=2;y=y/den;i+=1}}ret y}}pub fn main()->i32{{assert_equal(f({x}i32,3i32),{want}i32);ret 0}}')
  for ty,w in [('i32',32),('i64',64),('u32',32),('u64',64)]:
   check(f'fn f(x:{ty},d:{ty})->{ty}{{ret x/d}}pub fn main()->i32{{let unused:=f(1{ty},0{ty});ret 0}}',101)
   if ty[0]=='i':
    for op in ('/','%'):check(f'fn f(x:{ty})->{ty}{{ret x{op}-1{ty}}}pub fn main()->i32{{let unused:=f({-(1<<(w-1))}{ty});ret 0}}',101)
 result={'programs':cases,'compilation_execution_checks':checks,'paths':['fused','standalone','linked'],'failures':[]}
 if a.output:a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n')
 print(json.dumps(result))
if __name__=='__main__':main()
