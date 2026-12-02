#!/usr/bin/env python3
"""R292 runtime-comparison x86-64 process-ABI differential oracle.

Tests the *same ELF* with changing stdin, including EOF, across all six
signed i32 comparisons and both source operand orders. No source-side
constant-folding can satisfy this test.
"""
from pathlib import Path
import operator
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parents[2]
NEW=ROOT/'tools/experimental/r292/build_source.sh'
OPS={'<':operator.lt,'>':operator.gt,'==':operator.eq,'!=':operator.ne,'<=':operator.le,'>=':operator.ge}
SAMPLES=(b'',b'\x00',b'\x00\x00',b'\x00\x01',b'\x01\x00',b'\xff\xff',
         b'\xff\x00',b'\x00\xff',b'\x7f\x80',b'\x80\x7f',b'\x03\x02',b'\x02\x03')
N=0

def check(flag,message):
 global N
 N+=1
 if not flag:raise AssertionError(message)

def run(args,inp=b''):
 return subprocess.run([str(x) for x in args],cwd=ROOT,capture_output=True,input=inp,timeout=15)

def main():
 with tempfile.TemporaryDirectory(prefix='kru-r292-runtime-matrix-') as t:
  d=Path(t)
  for op,cmpfn in OPS.items():
   for swap in (False,True):
    name=f'cmp_{list(OPS).index(op)}_{int(swap)}'
    first,second=('b','a') if swap else ('a','b')
    src=d/(name+'.kru')
    src.write_text('fn main()->i64{var v:i64=2;let a:i32=getc();let b:i32=getc();'
                   f'if {first}{op}{second}'+'{v=v+5;}else{v=v+8;}ret v;}\n')
    old=d/(name+'.legacy.elf');new=d/(name+'.new.elf')
    for desc,argv in [('wide',[ROOT/'kru','wide-native',src,old]),
                      ('r292',['sh',NEW,src,new])]:
     p=run(argv)
     check(p.returncode==0,(name,desc,'compile',p.returncode,p.stderr[-300:]))
    for sample in SAMPLES:
     a=sample[0] if len(sample)>=1 else -1
     b=sample[1] if len(sample)>=2 else -1
     lhs,rhs=(b,a) if swap else (a,b)
     expected=7 if cmpfn(lhs,rhs) else 10
     for backend,exe in [('wide',old),('r292',new)]:
      p=run([exe],sample)
      check((p.returncode,p.stdout)==(expected,b''),
            (name,backend,sample.hex(),expected,p.returncode,p.stdout))
  source=d/'three_reads.kru'
  source.write_text('fn main()->i64{var v:i64=2;let a:i32=getc();let b:i32=getc();'
                    'let c:i32=getc();if a>b{v=v+5;}else{v=v+8;}ret v;}\n')
  out=d/'invalid.elf'
  p=run(['sh',NEW,source,out])
  check(p.returncode!=0,'three ordered reads must still fail closed')
  check(not out.exists(),'unsupported three-read source published an ELF')
  print('R292 runtime ABI/cmp matrix:',N,'assertions passed on 12 source forms / 144 executions per backend')

if __name__=='__main__':main()
