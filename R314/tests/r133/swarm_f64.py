#!/usr/bin/env python3
"""Deterministic adversarial source-level binary64 *bit* intrinsic tests.

DEVELOPMENT ONLY. Independent GCC/Clang references compile C; Kru remains
first-party-native. Every case checks full 64-bit results and separate compiler
paths. On failure save a deterministic reproducer, never just discard the seed.
"""
import argparse, concurrent.futures, hashlib, json, random, struct, subprocess, tempfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
KRU=ROOT/'kru'
OPS=('add','sub','mul','div')
EDGES=[0,0x8000000000000000,0x3ff0000000000000,0xbff0000000000000,
       0x4000000000000000,0xc000000000000000,0x7ff0000000000000,
       0xfff0000000000000,1,0x8000000000000001,0x000fffffffffffff,
       0x0010000000000000,0x7fefffffffffffff,0x7ff8000000000000,
       0x7ff0000000000001,0x7ff8000000000001,0xfff8000000000002,
       0x3fd5555555555555,0x3cb0000000000000]
C='''#include <stdio.h>\n#include <stdint.h>\n#include <stdlib.h>\nint main(int argc,char**argv){if(argc!=4)return 2;
union {double f;uint64_t u;} a,b,z;
a.u=strtoull(argv[2],0,10);b.u=strtoull(argv[3],0,10);
volatile double x=a.f,y=b.f; switch(argv[1][0]) {
case 'a':z.f=x+y;break;case 's':z.f=x-y;break;
case 'm':z.f=x*y;break;case 'd':z.f=x/y;break;
default:return 3;}printf("%016llx\\n",(unsigned long long)z.u);return 0;}
'''
def run(argv,timeout=8):
 try: return subprocess.run([str(a) for a in argv],capture_output=True,timeout=timeout)
 except subprocess.TimeoutExpired: raise AssertionError(('timeout',[str(a) for a in argv]))
def source(op,a,b,e,shape,nan_class=False):
 call=f'f64_{op}_bits'
 prefix=f'''fn operate(a:u64,b:u64)->u64{{ret {call}(a,b)}}
fn routed(a:u64,b:u64)->u64{{if a==b{{ret {call}(a,b)}}else{{ret operate(a,b)}}}}
'''
 # Bracket and call order intentionally vary, while always checking same bits.
 def check(expr):
  # IEEE NaN payload selection is not constrained to one specific bit string.
  # Require the result to be a *quiet NaN*, including its class bit, without
  # pretending all compiler optimization settings preserve one payload.
  if nan_class:
   return f'assert_equal(({expr}) & 9221120237041090560u64,9221120237041090560u64);'
  return f'assert_equal({expr},{e}u64);'
 body=[f'let a := {a}u64;',f'let b := {b}u64;',check(f'{call}(a,b)'),
       check('operate(a,b)'),check('routed(a,b)')]
 if shape%3==1:body.insert(2,f'let v := operate({a}u64,{b}u64);'+check('v'))
 if shape%3==2:body.insert(2,f'var v := {call}(a,b);'+check('v'))
 return prefix+'pub fn main()->i32{'+''.join(body)+'ret 0}\n'
def oracle(builds,op,a,b):
 results=[]
 for cfg,exe in builds.items():
  p=run([exe,op,str(a),str(b)])
  if p.returncode:raise AssertionError(('oracle_error',cfg,p.stderr.decode('utf-8','replace')))
  results.append((cfg,p.stdout.strip().decode()))
 return results

def main():
 ap=argparse.ArgumentParser();ap.add_argument('--cases',type=int,default=96)
 ap.add_argument('--workers',type=int,default=6)
 ap.add_argument('--output',type=Path,default=ROOT/'evidence/r133/swarm_f64.json')
 ap.add_argument('--seed',type=int,default=1330133)
 ap.add_argument('--compilers',nargs='+',choices=('gcc','clang'),default=['gcc','clang'],help='explicit oracle set; default still requires both compilers')
 args=ap.parse_args()
 import shutil
 for cc in args.compilers:
  if not shutil.which(cc):ap.error(f'oracle compiler {cc} unavailable; install it or explicitly select --compilers (reduced qualification)')
 cases=[];rng=random.Random(args.seed)
 for i in range(args.cases):
  if i<len(EDGES)*len(EDGES):a,b=EDGES[i//len(EDGES)],EDGES[i%len(EDGES)]
  else:a,b=rng.getrandbits(64),rng.getrandbits(64)
  op=OPS[i%len(OPS)]
  cases.append((i,op,a,b))
 with tempfile.TemporaryDirectory(prefix='kru-r133-swarm-') as temp:
  d=Path(temp);(d/'oracle.c').write_text(C)
  builds={}
  for cc in args.compilers:
   for opt in ('-O0','-O2','-O3'):
    exe=d/f'{cc}{opt}';p=run([cc,opt,'-std=c11','-ffp-contract=off','-fno-fast-math','-frounding-math',d/'oracle.c','-o',exe]);
    if p.returncode:raise AssertionError((cc,opt,p.stderr.decode()))
    builds[(cc,opt)]=exe
  oracle_results={};disagreements=[];unresolved=[]
  for i,op,a,b in cases:
   refs=oracle(builds,op,a,b)
   values=[int(v,16) for _,v in refs]
   if len(set(values))!=1:
    # Strict binary64 admits more than one NaN payload/sign choice.
    # Skip only *exact* payload matching, but verify a quiet NaN in Kru.
    if all((v & 0x7ff8000000000000)==0x7ff8000000000000 for v in values):
     disagreements.append({'case':i,'operation':op,'a':a,'b':b,'references':refs,'validation':'quiet-NaN-class'})
     oracle_results[i]=(0,True)
     continue
    unresolved.append({'case':i,'operation':op,'a':a,'b':b,'references':refs})
    continue
   oracle_results[i]=(values[0],False)
  def check(case):
   i,op,a,b=case
   if i not in oracle_results:return None
   e,nan_class=oracle_results[i];path=d/f'case-{i}.kru';path.write_text(source(op,a,b,e,i,nan_class))
   hashes=[]
   for mode,env in (('fused',{}),('standalone',{'KRU_FUSED':'0'}),('linked',{})):
    out=d/f'case-{i}-{mode}.elf'
    cmd=[KRU,'build' if mode=='linked' else 'fast-build',path,out]
    import os
    p=subprocess.run([str(x) for x in cmd],capture_output=True,timeout=12,env=os.environ|env)
    if p.returncode:return {'case':i,'phase':'compile','mode':mode,'code':p.returncode,'stderr':p.stderr.decode('utf-8','replace')[:400], 'source':path.read_text()}
    p=run([out]);
    if p.returncode:return {'case':i,'phase':'execute','mode':mode,'code':p.returncode,'stderr':p.stderr.decode('utf-8','replace')[:400], 'source':path.read_text()}
    hashes.append(hashlib.sha256(out.read_bytes()).hexdigest())
   if hashes[0]!=hashes[1]:return {'case':i,'phase':'determinism','hashes':hashes,'source':path.read_text()}
   return ('pass',i)
  # Workload: parallel, separate output paths, independent seeds.
  with concurrent.futures.ThreadPoolExecutor(max_workers=args.workers) as pool:
   results=list(pool.map(check,cases))
  failures=[r for r in results if isinstance(r,dict)]+[dict(x,phase='oracle-disagreement-not-NaN') for x in unresolved]
  passed=sum(isinstance(r,tuple) for r in results)
  if failures:
   p=args.output.parent/'reproducers';p.mkdir(parents=True,exist_ok=True)
   for fail in failures:
    if 'source' in fail:(p/f"case-{fail['case']}.kru").write_text(fail['source'])
  evidence={'oracle_compilers':args.compilers,'cases':len(cases),'passed':passed,'nan_payload_oracle_disagreements':disagreements,'unresolved_oracle_disagreements':unresolved,
            'failures':failures[:40],'seed':args.seed,'workers':args.workers,
            'oracle_configurations':list(map(str,builds)),
            'note':'source-level u64-bit intrinsics, not first-class f64 source semantics'}
  args.output.parent.mkdir(parents=True,exist_ok=True);args.output.write_text(json.dumps(evidence,indent=2)+'\n')
  print(f'R133 SWARM: {passed}/{len(cases)} passed; {len(disagreements)} NaN payload consensus differences; {len(unresolved)} unresolved oracle differences; {len(failures)} failures')
  if failures:raise SystemExit(1)
if __name__=='__main__':main()
