#!/usr/bin/env python3
"""Catches stale range proofs, dropped producer traps, and incorrect cast cloning.
Expected results are explicit independent literals; every source runs through
fused, standalone and linked native paths.
"""
from pathlib import Path
import argparse,json,os,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[2]
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--output',type=Path,default=ROOT/'evidence/r139/contexts.json');a=ap.parse_args();rows=[]
 with tempfile.TemporaryDirectory(prefix='kru-r139-context-') as td:
  d=Path(td);src=d/'case.kru';out=d/'case.elf'
  def check(label,text,status=0):
   src.write_text(text);first=None
   for mode,env in [('fast-build',{}),('fast-build',{'KRU_FUSED':'0'}),('build',{})]:
    p=subprocess.run([ROOT/'kru',mode,src,out],capture_output=True,env=os.environ|env,timeout=15);assert p.returncode==0,(label,mode,p.stderr,text)
    if mode=='fast-build':
     if first is None:first=out.read_bytes()
     else:assert first==out.read_bytes(),(label,'pipeline mismatch')
    p=subprocess.run([out],capture_output=True,timeout=5);assert p.returncode==status,(label,mode,status,p.returncode,p.stderr)
    if status==101:assert p.stderr.startswith(b'kru:'),(label,p.stderr)
   rows.append(dict(label=label,status=status,paths=3))
  for kind in ('popcount','clz','ctz'):
   for w in (32,64):
    ty=f'u{w}';name=kind+str(w);mask=(1<<w)-1;zero=0 if kind=='popcount' else w;ones=w if kind=='popcount' else 0
    for target in ('i32','u32','i64','u64'):
     calc=f'fn calc(x:{ty})->{target}{{ret cast<{target}>({name}(x))}}'
     check(name+'->'+target,calc+f'pub fn main()->i32{{assert_equal(calc(0{ty}),{zero}{target});assert_equal(calc({mask}{ty}),{ones}{target});ret 0}}')
    # count itself is pure; both argument arithmetic and narrowing after
    # an overwritten local remain observable, even if the count is unused.
    calc=f'fn calc(x:{ty},n:{ty})->u32{{let unused:=cast<u32>({name}(x/n));ret 7u32}}'
    check(name+'-dead-producer-divide',calc+f'pub fn main()->i32{{let y:=calc(1{ty},0{ty});ret 0}}',101)
    calc=f'fn calc(x:{ty},n:{ty})->u32{{ret cast<u32>({name}(x<<n))}}'
    check(name+'-producer-shift',calc+f'pub fn main()->i32{{let y:=calc(1{ty},{w}{ty});ret 0}}',101)
  # General guarded casts retain their call/guard fallback.
  for target,good,bad in [('u32',4294967295,4294967296),('i32',2147483647,2147483648),('i64',9223372036854775807,9223372036854775808)]:
   calc=f'fn calc(x:u64)->{target}{{ret cast<{target}>(x+0u64)}}'
   check('guarded-cast-'+target+'-good',calc+f'pub fn main()->i32{{assert_equal(calc({good}u64),{good}{target});ret 0}}')
   check('guarded-cast-'+target+'-bad',calc+f'pub fn main()->i32{{let y:=calc({bad}u64);ret 0}}',101)
  cases=[
   ('overwrite','var n:=clz64(x);n=x;ret cast<u32>(n)'),
   ('branch-merge','var n:=x;if c==0u64{n=clz64(x)}ret cast<u32>(n)'),
   ('loop-merge','var n:=clz64(x);var i:=0;while i<2{n=x;i+=1}ret cast<u32>(n)'),
   ('arithmetic','ret cast<u32>(clz64(x)+4294967296u64)'),
   ('byte-swap','ret cast<u32>(bswap64(x))'),
  ]
  for label,body in cases:
   x=1 if label=='byte-swap' else 4294967296
   calc=f'fn calc(x:u64,c:u64)->u32{{{body}}}'
   check(label,calc+f'pub fn main()->i32{{let y:=calc({x}u64,1u64);ret 0}}',101)
  # Checked signed conversions still trap in both directions.
  for label,expr,arg,ty in [('signed-negative','cast<u64>(x+0i64)',-1,'i64'),('signed-small-negative','cast<u32>(x+0i64)',-1,'i64'),('unsigned-high','cast<i32>(x+0u32)',2147483648,'u32')]:
   rt='u64' if label=='signed-negative' else 'u32' if label=='signed-small-negative' else 'i32'
   check(label,f'fn calc(x:{ty})->{rt}{{ret {expr}}}pub fn main()->i32{{let y:=calc({arg}{ty});ret 0}}',101)
  # Counts with spills, recursion, nested casts and a live full-width input.
  held=''.join(f'let a{i}:=x^{i+19}u64;' for i in range(12));suffix=''.join(f'^a{i}' for i in range(12))
  calc=f'fn depth(n:i32)->u64{{if n==0{{ret 7u64}}ret depth(n-1)+1u64}}fn calc(x:u64)->u64{{{held}let y:=cast<u32>(ctz64(x));let z:=depth(2);ret cast<u64>(y)^z^x{suffix}}}'
  # For x=0, ctz=64; xor19..30 =12; depth2=9 =>64^9^12=69.
  check('spill-recursion-live-input',calc+'pub fn main()->i32{assert_equal(calc(0u64),69u64);ret 0}')
  # User loop prevents caller inlining, combines mutable count carriers.
  check('nested-count-casts','fn calc(x:u64)->u32{var y:=x;var i:=0;while i<4{y=cast<u64>(cast<u32>(clz64(y)));i+=1}ret cast<u32>(y)}pub fn main()->i32{assert_equal(calc(0u64),58u32);ret 0}')
 result=dict(source_programs=len(rows),native_executions=len(rows)*3,panic_executions=sum(r['paths'] for r in rows if r['status']==101),profiles=rows,failures=[])
 a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result))
if __name__=='__main__':main()
