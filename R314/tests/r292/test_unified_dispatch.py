#!/usr/bin/env python3
"""R292 opt-in multi-backend compatibility dispatcher safety and coverage."""
from pathlib import Path
import os
import subprocess
import tempfile
ROOT=Path(__file__).resolve().parents[2]
CLI=ROOT/'tools/experimental/r292/unified_build.sh'
N=0

def check(x,description):
 global N
 N+=1
 if not x:raise AssertionError(description)

def run(argv,inp=b''):
 return subprocess.run([str(x) for x in argv],cwd=ROOT,input=inp,capture_output=True,timeout=15)

PAIR=('struct P{x:i32,y:i32}\nfn f(n:i32)->P{var x:i32=1;for i in 0..n{x=x+2;}ret P{x:x,y:4};}\n'
      'fn main()->i32{let q:=f(5);ret q.x+q.y;}\n')
OWN=('fn make(n:i32)->own buffer{own b:buffer=buf(n);b[0]=73;ret moveown(b);}\n'
     'fn main()->i32{own v:buffer=make(1024);ret v[0];}\n')
DUAL=('fn main()->i64{var v:i64=2;let a:i32=getc();let b:i32=getc();'
      'if a>b{v=v+5;}else{v=v+8;}ret v;}\n')
BAD='fn main()->i32{ret nope;}\n'
REC='fn fact(n:i32)->i32{if n==0{ret 1;}ret n*fact(n-1);}\nfn main()->i32{ret fact(4);}\n'


def main():
 with tempfile.TemporaryDirectory(prefix='r292-unified-') as t:
  d=Path(t)
  cases=[('pair',PAIR,'--auto',15,b'',b'','wide-native'),
         ('owner',OWN,'--auto',73,b'',b'','default-build'),
         ('two_read',DUAL,'--auto',7,b'\x03\x02',b'','default-build'),
         ('machine',DUAL,'--require-machine',7,b'\x03\x02',b'','experimental-r292-machine'),
         ('pair_wide',PAIR,'--require-wide',15,b'',b'','wide-native'),
         ('owner_default',OWN,'--require-default',73,b'',b'','default-build')]
  for name,src,mode,exit_status,stdin,stdout,backend in cases:
   source=d/(name+'.kru');source.write_text(src)
   dst=d/(name+'.elf')
   c=run(['sh',CLI,source,dst,mode])
   check(c.returncode==0,(name,'compile',c.returncode,c.stderr))
   check(dst.is_file() and dst.stat().st_size>0,(name,'output absent'))
   check(backend.encode() in c.stderr,(name,'backend route not disclosed',c.stderr))
   x=run([dst],inp=stdin)
   check((x.returncode,x.stdout)==(exit_status,stdout),(name,'execution',x.returncode,x.stdout))
   second=run(['sh',CLI,source,dst,mode])
   check(second.returncode==17,(name,'output overwritten'))
  failures=[('strict_pair_default',PAIR,'--require-default'),
            ('strict_owner_wide',OWN,'--require-wide'),
            ('strict_machine_recursion',REC,'--require-machine'),
            ('both_reject_invalid',BAD,'--auto')]
  for name,src,mode in failures:
   source=d/(name+'.kru');source.write_text(src)
   dst=d/(name+'.elf')
   p=run(['sh',CLI,source,dst,mode])
   check(p.returncode!=0,(name,'invalid or unsupported accepted'))
   check(not dst.exists(),(name,'partial output'))
   check(not list(d.glob('.kru-r292-unified.*')),(name,'temporary directory leaked'))
  print('R292 full-language compatibility router:',N,'assertions passed; explicit provenance and strict failure modes verified')

if __name__=='__main__':main()
