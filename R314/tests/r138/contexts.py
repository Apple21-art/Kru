#!/usr/bin/env python3
"""Operations through real calls/spills/recursion and retained library APIs.
An unused nontrapping intrinsic must not remove an argument producer's panic.
"""
from pathlib import Path
import argparse,json,os,random,subprocess,tempfile
from smoke import OPS,ROOT
from values import model

def result(name,x,pressure):
 w=int(name[-2:]);mask=(1<<w)-1;y=x
 held=[x^((k+1)*12345) for k in range(12)] if pressure else []
 for i in range(3):y=(model(name,y)^1234567)&mask
 answer=y
 for v in held:answer^=v
 if pressure:answer^=23
 return answer&mask

def main():
 ap=argparse.ArgumentParser();ap.add_argument('--output',type=Path,default=ROOT/'evidence/r138/contexts.json');a=ap.parse_args();checks=panics=programs=0;rng=random.Random(138)
 with tempfile.TemporaryDirectory(prefix='kru-r138-context-') as td:
  d=Path(td);src=d/'case.kru';out=d/'case.elf'
  def check(text,status=0,n=1):
   nonlocal programs,checks,panics
   src.write_text(text);programs+=1;first=None
   for mode,env in [('fast-build',{}),('fast-build',{'KRU_FUSED':'0'}),('build',{})]:
    p=subprocess.run([ROOT/'kru',mode,src,out],capture_output=True,env=os.environ|env,timeout=15);assert p.returncode==0,(mode,p.stderr,text)
    if mode=='fast-build':
     if first is None:first=out.read_bytes()
     else:assert first==out.read_bytes(),'fused/standalone differ'
    p=subprocess.run([out],capture_output=True,timeout=5);assert p.returncode==status,(mode,status,p.returncode,p.stderr,text)
    if status==101:assert p.stderr.startswith(b'kru:');panics+=1
    else:checks+=n
  for name in OPS:
   w=int(name[-2:]);ty=f'u{w}';mask=(1<<w)-1;kind=name[:-2]
   for pressure in (False,True):
    held=''.join(f'let a{k}:=x^{(k+1)*12345}{ty};' for k in range(12)) if pressure else ''
    suffix=''.join(f'^a{k}' for k in range(12)) if pressure else ''
    delay=f'fn delay(n:i32)->{ty}{{if n<=0{{ret 17{ty}}}ret delay(n-1)+3{ty}}}' if pressure else ''
    extra=f'let z:=delay(2);' if pressure else ''
    if pressure:suffix+='^z'
    calc=f'fn calc(x:{ty})->{ty}{{{held}var y:=x;var i:=0;while i<3{{y={name}(y)^1234567{ty};i+=1}}{extra}ret y{suffix}}}'
    xs=[0,1,mask,1<<(w-1)]+[rng.getrandbits(w) for _ in range(8)]
    asserts=''.join(f'assert_equal(calc({x}{ty}),{result(name,x,pressure)}{ty});' for x in xs)
    check(delay+calc+'pub fn main()->i32{'+asserts+'ret 0}',n=len(xs))
   # Existing count APIs returnu32 at BOTH widths; bswap retains input width.
   rt=ty if kind=='bswap' else 'u32';x=rng.getrandbits(w)
   check(f'use std::math::{ty}::bitops::{kind} as op;\nfn wrapped(x:{ty})->{rt}{{ret op(x)}}pub fn main()->i32{{assert_equal(wrapped({x}{ty}),{model(name,x)}{rt});ret 0}}')
   # Dead result and zero/count extremes must not clobber a live input.
   check(f'fn keep(x:{ty})->{ty}{{let unused:={name}(x);ret x}}pub fn main()->i32{{assert_equal(keep({mask}{ty}),{mask}{ty});ret 0}}')
   check(f'fn bad(x:{ty},d:{ty})->{ty}{{let unused:={name}(x/d);ret 0{ty}}}pub fn main()->i32{{let z:=bad(1{ty},0{ty});ret 0}}',101)
  # Nested width changes and neighboring native FP-bit operations check type context.
  check('pub fn main()->i32{assert_equal(clz32(bswap32(1u32)),7u32);assert_equal(ctz64(bswap64(1u64)),56u64);assert_equal(popcount32(cast<u32>(popcount64(18446744073709551615u64))),1u32);assert_equal(popcount64(f64_add_bits(4607182418800017408u64,4607182418800017408u64)),1u64);ret 0}',n=4)
 resultdata=dict(source_programs=programs,full_width_assertions=checks,panic_executions=panics,paths=['fused','standalone','linked'],seed=138,failures=[],scope='loops, actual recursive calls,12 held values for spill pressure, nested type contexts, legacy library signatures, dead-output preservation and trapping argument producers; model/differential suite covers larger input domains')
 a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(resultdata,indent=2)+'\n');print(json.dumps(resultdata))
if __name__=='__main__':main()
