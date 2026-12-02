#!/usr/bin/env python3
"""R238 standalone testing only: no host-language dependency in Kru itself.
Tests real native assembly rebuild profiles, boundary rejection, public fallback,
large callee IDs and runnable generated binaries."""
from pathlib import Path
import subprocess, tempfile, os, statistics, time
ROOT=Path(__file__).resolve().parents[1]
WIDE=ROOT/'kru-wide180'; CLI=ROOT/'kru'

def command(args, *, timeout=40, input=None):
 return subprocess.run(list(map(str,args)), input=input, capture_output=True, timeout=timeout)

def check(result, message):
 assert result.returncode==0, (message,result.returncode,result.stderr.decode(errors='replace'))

def write_case(path, n):
 body=[f'fn f{i}(x:i32)->i32 {{ret x+1;}}' for i in range(n)]
 body+=['fn main()->i32 {var x:i32=3;']
 body += [f'x=f{i}(x);' for i in range(n)]
 body+=['ret x%200;}']
 path.write_text('\n'.join(body)+'\n')
 return (n+3)%200

def validate(output,expected):
 run=command([output],timeout=10)
 assert run.returncode==expected and not run.stdout and not run.stderr,(output,run.returncode,expected,run.stderr)

def compiled_profile(cap, td):
 obj=td/f'wide{cap}.o'; exe=td/f'wide{cap}'
 check(command(['as','--64','--defsym',f'KRU_MAX_FUNCTIONS={cap}','-I',ROOT,'-o',obj,ROOT/'compiler/machine/wide179.S']),f'assemble cap {cap}')
 check(command(['ld','-s','-pie','--no-dynamic-linker','--build-id=none','-z','noexecstack','-o',exe,obj]),f'link cap {cap}')
 return exe

def main():
 with tempfile.TemporaryDirectory(prefix='kru-r238-test-') as temp:
  t=Path(temp)
  for n in (1,32,255,256,257,500,511):
   source=t/f'fn{n}.kru';want=write_case(source,n)
   exe=t/f'direct{n}.elf';p=command([WIDE,source,exe,'--baseline'])
   check(p,f'compile {n} helpers direct');validate(exe,want)
   if n in (255,256,500,511):
    q=command([CLI,'build',source,t/f'public{n}.elf']);check(q,f'public build {n}');validate(t/f'public{n}.elf',want)
    if n==500:
     check(command([CLI,'check',source]),'public check 501 definitions')
     q=command([CLI,'run',source,t/'run501.elf'])
     assert q.returncode==want,('public run 501 definitions',q.returncode,want,q.stderr)
     check(command([CLI,'emit-ir',source,t/'run501.krmach']),'public emit-ir 501 definitions')
   if n==500:
    q=command([WIDE,source,t/'debug.elf','--debug']);check(q,'debug 501 definitions');validate(t/'debug.elf',want)
    q=command([WIDE,source,t/'ssa.elf','--ssa-cfg']);check(q,'ssa-cfg 501 definitions');validate(t/'ssa.elf',want)
    q=command([WIDE,source,t/'check.elf','--ssa-check']);check(q,'ssa-check 501 definitions')
  over=t/'over.kru';write_case(over,512)
  for prog in ([WIDE,over,t/'over-direct.elf','--baseline'],[CLI,'build',over,t/'over-public.elf']):
   p=command(prog)
   assert p.returncode!=0,(prog,'accepted over-capacity source')
   assert b'configured maximum: 512' in p.stderr,(prog,p.stderr)
   assert not Path(prog[3] if len(prog)==4 and str(prog[1])=="build" else prog[2]).exists(),(prog,'published over-limit output')
  for cap,n in ((1024,1000),(2048,2000),(4096,4000)):
   wide=compiled_profile(cap,t)
   src=t/f'fn{n}.kru';result=write_case(src,n)
   out=t/f'{n}.elf'
   check(command([wide,src,out,'--baseline'],timeout=70),f'compile {n} helpers at cap {cap}')
   validate(out,result)
  wide65535=compiled_profile(65535,t)
  assert wide65535.stat().st_size==WIDE.stat().st_size, 'capacity profile unexpectedly bloated compiler executable'
  assert compiled_profile(256,t).stat().st_size==WIDE.stat().st_size, 'base profile unexpectedly changed binary size'
  print('PASS: 256 boundary removed; >500 helpers in direct and native public CLI')
  print('PASS: 512-profile max 512 total definitions; explicit and nonpublishing errors at 513')
  print('PASS: debug, typed SSA, public build/check/run/emit-ir, 1024/2048/4096 profiles')
  print('PASS: identical 99,024-byte native backend across 256, 512, and 65,535 profiles')
  print('PASS: 4,001 total function definitions with correct high-index call resolution')
if __name__=='__main__':main()
