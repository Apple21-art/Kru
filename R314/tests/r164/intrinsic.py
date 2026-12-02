#!/usr/bin/env python3
"""Exact high-half multiply source/typed-wire regression, Python bigint oracle.

Only development tools use Python/binutils. Generated programs and all compiler
stages are freestanding native .S images. No timing claims are made here.
"""
from pathlib import Path
import argparse,hashlib,json,random,struct,subprocess,tempfile,sys
from intrinsic_build import ROOT,OUT,build
MASK=(1<<64)-1
SEED=0x164A11

def run(exe,data=b'',args=()):
 return subprocess.run([str(exe),*args],input=data,capture_output=True,timeout=15)
def checked(exe,data,args=()):
 p=run(exe,data,args)
 assert p.returncode==0,(str(exe),args,p.returncode,p.stderr.decode(errors='replace'))
 return p.stdout
def rejected(exe,data,name,args=()):
 p=run(exe,data,args)
 assert p.returncode in (1,2) and not p.stdout,(name,p.returncode,len(p.stdout),p.stderr)
def wire(source):
 h=checked(OUT/'source37.elf',source.encode(),('--typed',))
 s=checked(OUT/'ssa37.elf',h)
 m=checked(OUT/'ssa37.elf',s)
 return h,s,m
def compile_source(source,mode='standalone'):
 b=source.encode()
 if mode=='fused':return checked(OUT/'fused.elf',b)
 return checked(OUT/'machine37.elf',wire(source)[2])
def execute(blob,d,name):
 path=d/name;path.write_bytes(blob);path.chmod(0o755)
 p=run(path);assert p.returncode==0,(name,p.returncode,p.stderr.decode(errors='replace'))
def record_offsets(blob):
 f,n=struct.unpack_from('<II',blob,8);base=16+8*f
 return f,n,base,[base+8*i for i in range(n)]
def changed(blob,off,value,fmt='B'):
 b=bytearray(blob);struct.pack_into('<'+fmt,b,off,value);return bytes(b)
def src_case(a,b,i):
 e=(a*b)>>64
 prefix='fn op(a:u64,b:u64)->u64{ret mul_hi_u64(a,b)}\n'
 shape=i%6
 if shape==0:
  expr=f'mul_hi_u64({a}u64,{b}u64)';body=f'assert_equal({expr},{e}u64);'
 elif shape==1:
  body=f'let a:={a}u64;let b:={b}u64;assert_equal(op(a,b),{e}u64);assert_equal(op(b,a),{e}u64);'
 elif shape==2:
  prefix+='fn routed(a:u64,b:u64,k:u64)->u64{var x:=0u64;if k==0u64{x=mul_hi_u64(a,b)}else{x=mul_hi_u64(b,a)}ret x}\n'
  body=f'assert_equal(routed({a}u64,{b}u64,0u64),{e}u64);assert_equal(routed({a}u64,{b}u64,1u64),{e}u64);'
 elif shape==3:
  prefix+='fn lp(a:u64,b:u64,n:u64)->u64{var x:=a;var y:=b;var i:=0u64;while i<n{x=mul_hi_u64(x,y);y=y+1u64;i=i+1u64}ret x^y}\n'
  x,y=a,b
  for _ in range(5):x,y=(x*y)>>64,(y+1)&MASK
  body=f'assert_equal(lp({a}u64,{b}u64,5u64),{x^y}u64);assert_equal(lp({a}u64,{b}u64,0u64),{a^b}u64);'
 elif shape==4:
  prefix+='struct Pair{lo:u64,hi:u64}\nfn pair(a:u64,b:u64)->Pair{let p:=Pair{lo:a*b,hi:mul_hi_u64(a,b)};ret p}\nfn again(a:u64,b:u64)->Pair{ret pair(a,b)}\n'
  body=f'let p:=again({a}u64,{b}u64);assert_equal(p.lo,{(a*b)&MASK}u64);assert_equal(p.hi,{e}u64);assert_equal(mul_hi_u64(p.lo,p.hi),{(((a*b)&MASK)*e)>>64}u64);'
 else:
  # At least eight simultaneously live values, live SysV RDX input, a
  # nontrivial call, high callee register colors, and canonical spills.
  prefix+='fn keep(x:u64)->u64{var i:=0u64;var y:=x;while i<2u64{y=y+1u64;i=i+1u64}ret y}\n'
  prefix+='fn pressure(a:u64,b:u64,c:u64,d:u64,e:u64,f:u64,g:u64,h:u64)->u64{let x:=mul_hi_u64(a,b);let y:=keep(x);ret y^a^b^c^d^e^f^g^h}\n'
  exp=((e+2)&MASK)^a^b^3^5^7^11^13^17
  body=f'assert_equal(pressure({a}u64,{b}u64,3u64,5u64,7u64,11u64,13u64,17u64),{exp}u64);'
 return prefix+'pub fn main()->i32{'+body+'ret 0}\n'
def negatives():
 cases=[]
 for t,v in [('i32','1'),('u32','1u32'),('i64','1i64')]:
  cases += [f'pub fn main()->i32{{let a:{t}:={v};let b:=1u64;let x:=mul_hi_u64(a,b);ret 0}}',f'pub fn main()->i32{{let a:{t}:={v};let b:=1u64;let x:=mul_hi_u64(b,a);ret 0}}']
 cases += ['pub fn main()->i32{let x:=mul_hi_u64();ret 0}',
 'pub fn main()->i32{let x:=mul_hi_u64(1u64);ret 0}',
 'pub fn main()->i32{let x:=mul_hi_u64(1u64,2u64,3u64);ret 0}',
 'pub fn main()->i32{let x:i64:=mul_hi_u64(1u64,2u64);ret 0}',
 'fn mul_hi_u64(a:u64,b:u64)->u64{ret a} pub fn main()->i32{ret 0}',
 'pub fn main()->i32{let mul_hi_u64:=1u64;ret 0}',
 'const mul_hi_u64:u64=1u64; pub fn main()->i32{ret 0}']
 for i,s in enumerate(cases):rejected(OUT/'source37.elf',s.encode(),f'bad source {i}',('--typed',))
 # Exact reserved name: a longer user function remains legal.
 checked(OUT/'source37.elf',b'fn mul_hi_u64_extra(a:u64)->u64{ret a} pub fn main()->i32{ret 0}',('--typed',))
 return len(cases)
def malformed():
 source='fn op(a:u64,b:u64)->u64{ret mul_hi_u64(a,b)} pub fn main()->i32{assert_equal(op(18446744073709551615u64,18446744073709551615u64),18446744073709551614u64);ret 0}'
 h,s,m=wire(source);count=0
 for blob,stage,label in [(h,OUT/'ssa37.elf','HIR'),(m,OUT/'machine37.elf','Machine')]:
  f,n,base,offs=record_offsets(blob);op=next(o for o in offs if blob[o]==60)
  owner=next(i for i in range(f) if struct.unpack_from('<H',blob,16+i*8)[0] <= (op-base)//8 < sum(struct.unpack_from('<HH',blob,16+i*8)))
  for off,val,fmt,name in [(op+4,1,'I','reserved immediate'),(op,61,'B','unknown opcode'),(op+2,254,'B','bad A'),(op+3,254,'B','bad B')]:
   rejected(stage,changed(blob,off,val,fmt),label+' '+name);count+=1
  # Independent declared source/destination type corruption, including unknown.
  if label=='HIR':mapoff=base+n*8+16+f+owner*256
  else:mapoff=base+n*8+16+owner*273+17
  for field in (1,2,3):
   for tag in (0,1,2,4):
    rejected(stage,changed(blob,mapoff+blob[op+field],tag),f'{label} field {field} tag {tag}');count+=1
  # A syntactically in-range, correctly typed but undefined late operand.
  bad=bytearray(blob);bad[op+3]=200;bad[mapoff+200]=3
  rejected(stage,bad,label+' undefined late B');count+=1
  # Untyped formats cannot smuggle the new instruction.
  rejected(stage,blob[:8].replace(b'059',b'037').replace(b'62',b'31')+blob[8:],label+' untyped header');count+=1
 # Incoming SSA is compared against independently recomputed canonical records.
 hs=struct.unpack_from('<I',s,8)[0];n=struct.unpack_from('<I',s,12)[0]
 op=next(32+hs+96*i for i in range(n) if struct.unpack_from('<I',s,32+hs+96*i+4)[0]==60)
 for rel,v in [(4,61),(12,0),(16,511),(20,1)]:
  rejected(OUT/'ssa37.elf',changed(s,op+rel,v,'I'),'forged SSA mul_hi');count+=1
 # Both uses must be reported in the reverse-use graph; CSE has a pure opcode.
 graph=checked(OUT/'ssa37.elf',s,('--experimental-ssa-graph',))
 assert graph[:8]==b'KRUGR090'
 for mode in ('--experimental-ssa-demand','--experimental-ssa-cse'):
  checked(OUT/'machine37.elf',checked(OUT/'ssa37.elf',s,(mode,)))
 checked(OUT/'ssa37.elf',h,('--experimental-effects',))
 return count

def large(d):
 # >64 functions and >511 records force the reused local161 workspace and
 # replay carrier. Alternate loop bodies test reset/PHI state on successive fns.
 text=[]
 for i in range(76):
  text.append(f'fn f{i}(a:u64,b:u64)->u64{{var x:=a;var k:=0u64;while k<2u64{{x=mul_hi_u64(x,b);k=k+1u64}}ret x}}')
 a,b=MASK,MASK;x=((a*b)>>64)*b>>64
 text.append(f'pub fn main()->i32{{assert_equal(f75({a}u64,{b}u64),{x}u64);assert_equal(f0({a}u64,{b}u64),{x}u64);ret 0}}')
 source='\n'.join(text)
 h,s,m=wire(source);assert h[:8]==b'KRHIR161' and s[:8]==b'KRFN0161' and m[:8]==b'KRMAC161'
 for mode in ('standalone','fused'):execute(compile_source(source,mode),d,'large-'+mode)
 bad=bytearray(h);f,n,base,offs=record_offsets(h);off=next(o for o in reversed(offs) if h[o]==60);bad[off+3]=200
 mapoff=base+n*8+16+f+75*256;bad[mapoff+200]=3
 rejected(OUT/'ssa37.elf',bad,'late local161 undefined operand')
 return {'functions':f,'HIR_records':n}
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--red',action='store_true');ap.add_argument('--no-build',action='store_true');ap.add_argument('--cases',type=int,default=192);args=ap.parse_args()
 probe=src_case(MASK,MASK,0)
 if args.red:
  p=run(ROOT/'compiler/prebuilt/kru-source37.elf',probe.encode(),('--typed',))
  assert p.returncode!=0 and not p.stdout,'baseline unexpectedly supports intrinsic'
  print('RED: immutable R163 frontend rejects mul_hi_u64 with zero output');return
 if not args.no_build:build()
 rng=random.Random(SEED);edges=[0,1,2,(1<<32)-1,1<<32,(1<<32)+1,(1<<63)-1,1<<63,(1<<63)+1,MASK-1,MASK]
 cases=[(a,b) for a in edges for b in edges]+[(rng.getrandbits(64),rng.getrandbits(64)) for _ in range(args.cases)]
 with tempfile.TemporaryDirectory(prefix='kru-intrinsic164-') as temp:
  d=Path(temp)
  for i,(a,b) in enumerate(cases):
   source=src_case(a,b,i)
   for mode in ('standalone','fused'):execute(compile_source(source,mode),d,f'case-{i}-{mode}')
  negative=negatives();bad=malformed();large_result=large(d)
 report={'oracle':'Python unbounded integer product >>64','seed':SEED,'edge_pairs':121,'random_pairs':args.cases,'source_shapes':['literal','call+commuted','branch PHI','loop PHI+operand overwrite','two-GPR return','eight live args+call+spill'],'executions':len(cases)*2,'source_negatives':negative,'wire_negatives':bad+1,'large_carrier':large_result,'flows':['fused one-pass','standalone HIR->SSA->Machine->native'],'source_sha256':{str(p.relative_to(ROOT)):hashlib.sha256(p.read_bytes()).hexdigest() for p in [ROOT/'compiler/frontend/source37.S',ROOT/'compiler/ssa/ssa37.S',ROOT/'compiler/ssa/ssa_demand.S',ROOT/'compiler/ssa/rewrite_prune.S',ROOT/'compiler/machine/machine37.S']}}
 out=ROOT/'docs/evidence/r164/intrinsic.json';out.parent.mkdir(parents=True,exist_ok=True);out.write_text(json.dumps(report,indent=2)+'\n')
 print(json.dumps(report,indent=2))
if __name__=='__main__':main()
