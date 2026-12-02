#!/usr/bin/env python3
"""Actual source-program composition across the native pipeline.
No host numerical implementation participates in the compiled Kru programs.
"""
from pathlib import Path
import argparse,importlib.util,json,math,os,struct,subprocess as S,tempfile
R=Path(__file__).resolve().parents[2]
def run(argv,**kw):return S.run([str(a) for a in argv],capture_output=True,timeout=90,**kw)
def resolve(src,out):
 p=run(['bash','-c','root=$1; source "$root/tools/modules/resolve.sh"; kru_resolve_source "$2" "$3"','_',R,src,out]);assert p.returncode==0,p.stderr.decode()
def basic(functions=52,steps=16):
 m=load(R/'tests/r161/frontend_capacity.py','fronttest');return m.program(functions,steps)
def load(path,name):
 sp=importlib.util.spec_from_file_location(name,path);m=importlib.util.module_from_spec(sp);sp.loader.exec_module(m);return m

def math_source():
 t=load(R/'tests/r160/test_real.py','realtest');cases=t.cases(1600160,0)
 groups={}
 for c in cases:groups.setdefault((c['module'],c['name']),[]).append(c)
 chosen=[]
 for key,cs in sorted(groups.items()):
  def score(c):
   e=c['expected']
   if c['integer']:return (int(e!=0),int(any(x!=0 for x in c['args'])))
   x=t.value(e)
   return (int(math.isfinite(x) and .01<abs(x)<100),int(math.isfinite(x) and x!=0))
  chosen.append(max(cs,key=score))
 # disc160/mod.kru is the modular arithmetic module, not an aggregate index.
 lines=['use std::math::real160;',*[f'use std::math::disc160::{m};' for m in ['mod','int','comb','prime','factor']],
 'fn checked_key(x:u64)->u64{if (x & 9223372036854775808u64)!=0u64{ret x^18446744073709551615u64}ret x|9223372036854775808u64}']
 checks=[]
 for i,c in enumerate(chosen):
  name=f'check_{i}';call=f'math::real160::{c["module"]}::{c["name"]}('+','.join(t.literal(x,ty) for x,ty in zip(c['args'],c['types']))+')'
  lines.append(f'fn {name}()->i32{{'+t.expected_check(c,call,1)+'ret 0}')
  checks.append(name)
 exact=[('mod','add',[18446744073709551614,3,18446744073709551615],2),('mod','sub',[1,2,18446744073709551615],18446744073709551614),('mod','mul',[18446744073709551614,18446744073709551614,18446744073709551615],1),('mod','pow',[7,123,97],pow(7,123,97)),('mod','inverse',[37,101],pow(37,-1,101)),('int','gcd',[18446744073709551615,18446744073709551614],1),('int','lcm',[12,18],36),('int','ceil_div',[18446744073709551615,3],6148914691236517205),('int','floor_log2',[1<<63],63),('int','isqrt',[(1<<64)-1],4294967295),('int','is_square',[18446744065119617025],1),('comb','factorial',[20],math.factorial(20)),('comb','fibonacci',[93],12200160415121876738),('comb','binomial',[66,33],math.comb(66,33)),('comb','permute',[20,3],6840),('comb','catalan',[36],11959798385860453492),('prime','is_prime',[18446744073709551557],1),('factor','count',[360],24),('factor','totient',[360],96),('factor','mobius',[30],0)]
 for module,name,args,expected in exact:
  fn=f'check_{len(checks)}';expr=f'math::disc160::{module}::{name}('+','.join(str(x)+'u64' for x in args)+')'
  lines.append(f'fn {fn}()->i32{{assert_equal({expr},{expected}u64);ret 0}}');checks.append(fn)
 assert len(chosen)==47 and len(exact)==20
 batches=[checks[i:i+16] for i in range(0,len(checks),16)]
 for i,batch in enumerate(batches):lines.append(f'fn group_{i}()->i32{{'+''.join(f'assert_equal({fn}(),0);' for fn in batch)+'ret 0}')
 lines.append('pub fn main()->i32{'+''.join(f'assert_equal(group_{i}(),0);' for i in range(len(batches)))+'ret 0}')
 return '\n'.join(lines)+'\n'

def candidate(source,d,stem):
 src=d/(stem+'.kru');src.write_text(source);resolved=d/(stem+'.resolved.kru');resolve(src,resolved)
 front=run([R/'compiler/prebuilt/kru-source37.elf','--typed'],input=resolved.read_bytes());assert front.returncode==0,front.stderr.decode()
 ssa=run([R/'compiler/prebuilt/kru-ssa37.elf'],input=front.stdout);assert ssa.returncode==0,ssa.stderr.decode()
 mir=run([R/'compiler/prebuilt/kru-ssa37.elf'],input=ssa.stdout);assert mir.returncode==0,mir.stderr.decode()
 exe=run([R/'compiler/prebuilt/kru-machine37.elf'],input=mir.stdout);assert exe.returncode==0,exe.stderr.decode()
 file=d/(stem+'.elf');file.write_bytes(exe.stdout);file.chmod(0o755);p=run([file]);assert p.returncode==0,(p.returncode,p.stderr.decode(),stem)
 obj=run([R/'compiler/prebuilt/kru-elf-object34.elf'],input=exe.stdout);assert obj.returncode==0,obj.stderr.decode()
 packet=b'KRULNK35'+struct.pack('<III',1,0,len(obj.stdout))+obj.stdout
 link=run([R/'compiler/prebuilt/kru-elf-link37.elf'],input=packet);assert link.returncode==0,link.stderr.decode()
 linked=d/(stem+'.linked');linked.write_bytes(link.stdout);linked.chmod(0o755);p=run([linked]);assert p.returncode==0,(p.returncode,p.stderr.decode(),stem)
 nf,nh=struct.unpack_from('<II',front.stdout,8);mf,mn=struct.unpack_from('<II',mir.stdout,8)
 for ext,blob in [('hir',front.stdout),('ssa',ssa.stdout),('machine',mir.stdout)]: (d/(stem+'.'+ext)).write_bytes(blob)
 return dict(name=stem,functions=nf,HIR_records=nh,Machine_records=mn,HIR_bytes=len(front.stdout),SSA_bytes=len(ssa.stdout),ELF_bytes=len(exe.stdout),object_bytes=len(obj.stdout),linked_bytes=len(link.stdout),native_exit=0,linked_exit=0)

def main():
 ap=argparse.ArgumentParser();ap.add_argument('--baseline',action='store_true');ap.add_argument('--baseline-root',type=Path);ap.add_argument('--only-math',action='store_true');a=ap.parse_args()
 out=R/'evidence/r161';out.mkdir(parents=True,exist_ok=True);d=R/'build/r161-integration';d.mkdir(parents=True,exist_ok=True)
 sources={'global_records':basic(),'math_all67':math_source(),'function255':basic(255,1)}
 if a.only_math:sources={'math_all67':sources['math_all67']}
 if a.baseline:
  if a.baseline_root is None:ap.error('--baseline requires --baseline-root pointing to the verified R160 tree')
  rows=[]
  for name,src in sources.items():
   p=d/(name+'.kru');p.write_text(src);q=run([a.baseline_root/'kru','fast-build',p,d/(name+'.baseline')]);assert q.returncode!=0,(name,'R160 unexpectedly accepted');rows.append(dict(name=name,baseline_exit=q.returncode,stderr=q.stderr.decode()))
  (out/'source-baseline.json').write_text(json.dumps(rows,indent=2)+'\n');print(json.dumps(rows));return
 rows=[candidate(src,d,name) for name,src in sources.items()];(out/'source-candidate.json').write_text(json.dumps(dict(status='PASS',rows=rows),indent=2)+'\n');print(json.dumps(rows))
if __name__=='__main__':main()
