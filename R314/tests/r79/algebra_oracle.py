#!/usr/bin/env python3
"""Development-only differential oracle for first-party R79 native algebra bricks.
Python generates/checks fixtures, but is not in the Kru production build path.
"""
from pathlib import Path
import json, os, random, subprocess, tempfile, time
ROOT=Path(__file__).resolve().parents[2]
RNG=random.Random(0x79A1CE)
M={"i32":32,"u32":32,"i64":64,"u64":64}
FORMS={
 'mul_one':'a*one', 'one_mul':'one*a', 'add_zero':'a+zero',
 'zero_add':'zero+a', 'sub_zero':'a-zero', 'xor_zero':'a^zero',
 'or_zero':'zero|a', 'and_zero':'a&zero', 'mul_zero':'zero*a',
 'zero_mul':'a*zero', 'self_xor':'a^a', 'self_sub':'a-a',
 'self_or':'a|a', 'self_and':'a&a',
 'chain':'((a*one)+zero)*one', 'chain2':'((zero|a)^zero)+zero',
 'two':'(a*one)+(a*one)',
}

def literal(v,t):
 w=M[t];mask=(1<<w)-1;v&=mask
 if t.startswith('u'): return f'{v}{t}'
 if v>>(w-1): return f'(0{t}-{(1<<w)-v}{t})' if v != 1<<(w-1) else f'((0{t}-{((1<<(w-1))-1)}{t})-1{t})'
 return f'{v}{t}'

def expected(form,a,w):
 mod=1<<w; x=a%mod
 if form in ('mul_zero','zero_mul','and_zero','self_xor','self_sub'): return 0
 if form=='two':return 2*x%mod
 return x


def run(args, **kwargs):return subprocess.run(args,check=True,stdout=subprocess.PIPE,stderr=subprocess.PIPE,**kwargs)

results=[]
with tempfile.TemporaryDirectory(prefix='kru-r79-algebra-') as scratch:
 path=Path(scratch)
 for t,w in M.items():
  mask=(1<<w)-1
  inputs=[0,1,2,3,17,63,(1<<(w-1))-1,1<<(w-1),mask,mask-1]
  inputs+= [RNG.getrandbits(w) for _ in range(6)]
  for form,expr in FORMS.items():
   lines=[f'fn f(a:{t})->{t} {{',f' let zero:=0{t}',f' let one:=1{t}', f' ret {expr}', '}','pub fn main()->i32 {']
   for a in inputs:
    lines.append(f' assert_equal(f({literal(a,t)}),{literal(expected(form,a,w),t)})')
   lines+=[' ret 0','}']
   source=path/f'{t}-{form}.kru';source.write_text('\n'.join(lines)+'\n')
   out=path/f'{t}-{form}.elf'
   try:
    run([str(ROOT/'kru'),'fast-build',str(source),str(out)],cwd=ROOT)
    run([str(out)],cwd=ROOT)
   except subprocess.CalledProcessError as ex:
    print(f'FAIL {t} {form}: {ex.stderr.decode(errors="replace")[:500]}');raise
   results.append(dict(type=t,form=form,inputs=len(inputs),output_bytes=out.stat().st_size))
   print(f'PASS {t} {form}',flush=True)
 # Semantics/fail-atomic test: a division by zero is never removed by 0*x.
 trap='''fn panic_example(a:u64)->u64 {let z:=0u64;let bad:=a/z; ret bad*0u64}\npub fn main()->i32 {let x:=panic_example(4u64);assert_equal(x,0u64);ret 0}\n'''
 (path/'trap.kru').write_text(trap)
 run([str(ROOT/'kru'),'fast-build',str(path/'trap.kru'),str(path/'trap')],cwd=ROOT)
 p=subprocess.run([str(path/'trap')],capture_output=True)
 assert p.returncode==101,(p.returncode,p.stderr)
 # Source equivalence of guarded branches and dynamic induction.
 branch='''fn branch(n:u64,x:u64)->u64 {var s:=0u64;var i:=0u64;while i<n {let zero:=0u64;let one:=1u64;s+=(one*x)+zero;i+=1u64}ret s}\npub fn main()->i32 {assert_equal(branch(5u64,7u64),35u64);assert_equal(branch(0u64,7u64),0u64);ret 0}\n'''
 (path/'branch.kru').write_text(branch)
 run([str(ROOT/'kru'),'fast-build',str(path/'branch.kru'),str(path/'branch')],cwd=ROOT)
 run([str(path/'branch')],cwd=ROOT)
 # Typed SSA revalidation and linked code path.
 run([str(ROOT/'kru'),'build',str(path/'branch.kru'),str(path/'linked')],cwd=ROOT)
 run([str(path/'linked')],cwd=ROOT)
 run([str(ROOT/'kru'),'typed-ssa',str(path/'branch.kru'),str(path/'branch.ssa')],cwd=ROOT)
 run([str(ROOT/'kru'),'ssa-machine',str(path/'branch.ssa'),str(path/'branch.mach')],cwd=ROOT)
 run([str(ROOT/'kru'),'machine-build',str(path/'branch.mach'),str(path/'branch-replay')],cwd=ROOT)
 run([str(path/'branch-replay')],cwd=ROOT)
 # Malformed typed HIR: multiply uninitialized vreg by proved zero;
 # optimization must NOT mask rejection of the undefined operand.
 import struct
 typed=bytearray(256);typed[1]=1;typed[2]=1;typed[5]=1
 hir=(b'KRHIR059'+struct.pack('<II',1,3)+struct.pack('<HHBxxx',0,3,0)+
      struct.pack('<BBBBI',1,1,0,0,0)+struct.pack('<BBBBI',4,2,5,1,0)+
      struct.pack('<BBBBI',6,2,0,0,0)+b'KRHTYP59'+struct.pack('<II',1,3)+bytes([1])+bytes(typed))
 assert len(hir)==16+8+3*8+16+257
 p=subprocess.run([str(ROOT/'compiler/prebuilt/kru-ssa37.elf')],input=hir,capture_output=True,cwd=ROOT)
 assert p.returncode!=0 and not p.stdout,p
 report={'revision':'R79','compiler':'native-first-party','programs':len(results),'tested_cases':sum(r['inputs'] for r in results),'results':results,'trap_status':101,'branch_direct_linked_replay':'pass','undefined_read_rejection':'pass'}
 out=ROOT/'docs/verification/r79';out.mkdir(parents=True,exist_ok=True)
 (out/'oracle.json').write_text(json.dumps(report,indent=2)+'\n')
 print('R79 oracle PASS:',report['programs'],'programs,',report['tested_cases'],'full-width assertions')
