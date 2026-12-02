#!/usr/bin/env python3
"""Observe rotations through calls, loops, register pressure and existing stdlib API."""
from pathlib import Path
import argparse,json,os,random,subprocess,tempfile
from rotates import model
ROOT=Path(__file__).resolve().parents[2]
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--output',type=Path);a=ap.parse_args();checks=0;programs=0;r=random.Random(135)
 with tempfile.TemporaryDirectory(prefix='kru-r135-context-') as td:
  d=Path(td);src=d/'test.kru';out=d/'out'
  def check(code,status=0):
   nonlocal checks,programs
   src.write_text(code);programs+=1;first=None
   for cmd,extra in [('fast-build',{}),('fast-build',{'KRU_FUSED':'0'}),('build',{})]:
    p=subprocess.run([ROOT/'kru',cmd,src,out],capture_output=True,timeout=10,env=os.environ|extra);assert p.returncode==0,(cmd,p.stderr,code)
    if cmd=='fast-build':
     if first is None:first=out.read_bytes()
     else:assert first==out.read_bytes(),'fused/standalone differs'
    p=subprocess.run([out],capture_output=True,timeout=4);assert p.returncode==status,(cmd,p.returncode,p.stderr,code)
    if status==101:assert p.stderr.startswith(b'kru:'),p.stderr
    checks+=1
  for w in (32,64):
   ty=f'u{w}';mask=(1<<w)-1
   for j in range(32):
    x=r.getrandbits(w);n=[0,w-1,w,w+1,mask,r.getrandbits(w)][j%6]
    y=x
    for _ in range(3):y=model(y,n,w,True)^1234567
    vals=[x^(k+1)*12345 for k in range(12)];want=(model(y,3,w,True)+23+sum(vals))&mask
    loc=''.join(f'let a{k}:=x^{(k+1)*12345}{ty};' for k in range(12));total='out+z+'+'+'.join(f'a{k}' for k in range(12))
    code=f'fn delay(n:i32)->{ty}{{if n<=0{{ret 17{ty}}}ret delay(n-1)+3{ty}}}fn spin(x:{ty},n:{ty})->{ty}{{var y:=x;var i:=0;while i<3{{y=rotl{w}(y,n)^1234567{ty};i+=1}}ret y}}fn calc(x:{ty},n:{ty})->{ty}{{{loc}let y:=spin(x,n);let z:=delay(2);let out:=rotl{w}(y,3{ty});ret {total}}}pub fn main()->i32{{assert_equal(calc({x}{ty},{n}{ty}),{want}{ty});ret 0}}'
    check(code)
   # Preserve the original library's amount:u32 API, including >width counts.
   for direction in ('rotl','rotr'):
    x=r.getrandbits(w);n=0xffffffff;want=model(x,n,w,direction=='rotl')
    check(f'use std::math::{ty}::bitops::{direction} as rotate;\npub fn main()->i32{{assert_equal(rotate({x}{ty},{n}u32),{want}{ty});ret 0}}')
   # A dead rotate may disappear; a checked divide producing its argument cannot.
   check(f'fn f(x:{ty},d:{ty})->{ty}{{let y:=x/d;let unused:=rotl{w}(y,0{ty});ret 0{ty}}}pub fn main()->i32{{let z:=f(1{ty},0{ty});ret 0}}',101)
  check('struct P{x:u64,y:u64}fn make(x:u64,n:u64)->P{let p:=P{x:rotl64(x,n),y:f64_add_bits(4607182418800017408u64,4611686018427387904u64)};ret p}pub fn main()->i32{let p:=make(81985529216486895u64,65u64);assert_equal(p.x,163971058432973790u64);assert_equal(p.y,4613937818241073152u64);assert_equal(rotr64(p.y,63u64),9227875636482146304u64);ret 0}')
  check('struct M{x:u32,y:u64}fn make(x:u32,n:u32)->M{let p:=M{x:rotr32(x,n),y:rotl64(f64_mul_bits(4607182418800017408u64,4611686018427387904u64),cast<u64>(n))};ret p}pub fn main()->i32{let p:=make(1u32,1u32);assert_equal(p.x,2147483648u32);assert_equal(p.y,9223372036854775808u64);ret 0}')
 result={'source_programs':programs,'compile_execute_checks':checks,'paths':['fused','standalone','linked'],'failures':[]}
 if a.output:a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n')
 print(json.dumps(result))
if __name__=='__main__':main()
