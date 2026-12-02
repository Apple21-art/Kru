#!/usr/bin/env python3
"""Native mixed-intrinsic call / branch / multi-value SSA chain differential oracle."""
import argparse,concurrent.futures,json,random,subprocess,tempfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
KRU=ROOT/'kru'
EDGE=(0,0x8000000000000000,1,0x0010000000000000,0x3ff0000000000000,
      0x4000000000000000,0x7ff0000000000000,0xfff0000000000000,
      0x7ff8000000000000,0x7ff0000000000001,0x7fefffffffffffff)
REF='''#include <stdio.h>\n#include <stdint.h>\n#include <stdlib.h>
int main(int argc,char**argv){if(argc!=5)return 2;
union{double f;uint64_t u;} a,b,c,d,v;
a.u=strtoull(argv[1],0,10);b.u=strtoull(argv[2],0,10);
c.u=strtoull(argv[3],0,10);d.u=strtoull(argv[4],0,10);
volatile double ab=a.f*b.f;volatile double abc=ab+c.f;
v.f=abc/d.f;printf("%016llx\\n",(unsigned long long)v.u);return 0;}
'''
def proc(cmd):return subprocess.run([str(x) for x in cmd],capture_output=True,timeout=10)
def make(a,b,c,d,expected,nan=False):
 def check(e):
  if nan:return 'assert_equal(('+e+') & 9221120237041090560u64,9221120237041090560u64);'
  return 'assert_equal('+e+','+str(expected)+'u64);'
 return f'''fn calculate(a:u64,b:u64,c:u64,d:u64)->u64{{
 let x:=f64_mul_bits(a,b);let y:=f64_add_bits(x,c);ret f64_div_bits(y,d)
}}
fn routed(a:u64,b:u64,c:u64,d:u64)->u64{{
 if a==b {{ret calculate(a,b,c,d)}} else {{ret f64_div_bits(f64_add_bits(f64_mul_bits(a,b),c),d)}}
}}
pub fn main()->i32{{
let a:={a}u64;let b:={b}u64;let c:={c}u64;let d:={d}u64;
{check('calculate(a,b,c,d)')}
{check('routed(a,b,c,d)')}
{check('f64_div_bits(f64_add_bits(f64_mul_bits(a,b),c),d)')}
ret 0}}
'''
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--cases',type=int,default=128);ap.add_argument('--workers',type=int,default=6)
 ap.add_argument('--output',type=Path,default=ROOT/'evidence/r133/chains.json');ap.add_argument('--compilers',nargs='+',choices=('gcc','clang'),default=['gcc','clang'],help='explicit oracle set; default still requires both compilers')
 args=ap.parse_args()
 import shutil
 for cc in args.compilers:
  if not shutil.which(cc):ap.error(f'oracle compiler {cc} unavailable; install it or explicitly select --compilers (reduced qualification)')
 rng=random.Random(0x133C0DE)
 with tempfile.TemporaryDirectory(prefix='kru-r133-chain-') as path:
  d=Path(path);(d/'ref.c').write_text(REF)
  bins=[]
  for cc in args.compilers:
   for opt in ('-O0','-O2','-O3'):
    binary=d/f'{cc}{opt}.elf';p=proc([cc,opt,'-ffp-contract=off','-fno-fast-math','-frounding-math',d/'ref.c','-o',binary]);assert p.returncode==0,(cc,opt,p.stderr)
    bins.append(binary)
  def case(i):
   # Independent deterministic RNG state per worker avoids scheduling-dependent cases.
   r=random.Random(0x133C0DE+i*7919)
   values=tuple(EDGE[(i+j*7)%len(EDGE)] if i<40 else r.getrandbits(64) for j in range(4))
   refs=[]
   for x in bins:
    p=proc([x,*map(str,values)]);assert p.returncode==0,(i,p.stderr)
    refs.append(int(p.stdout.strip(),16))
   exact=len(set(refs))==1
   quiet=all((x&0x7ff8000000000000)==0x7ff8000000000000 for x in refs)
   if not exact and not quiet:return {'case':i,'error':'unresolved reference difference','values':values,'refs':refs}
   src=d/f'chain{i}.kru';src.write_text(make(*values,refs[0],not exact))
   for mode in ('fast-build','build'):
    out=d/f'chain{i}-{mode}.elf';p=proc([KRU,mode,src,out])
    if p.returncode:return {'case':i,'error':'compile','mode':mode,'stderr':p.stderr.decode('utf8','replace'),'source':src.read_text()}
    p=proc([out]);
    if p.returncode:return {'case':i,'error':'execute','mode':mode,'code':p.returncode,'source':src.read_text()}
   return ('passed',i,not exact)
  with concurrent.futures.ThreadPoolExecutor(max_workers=args.workers) as pool:rs=list(pool.map(case,range(args.cases)))
  failures=[x for x in rs if isinstance(x,dict)]
  if failures:
   rep=args.output.parent/'reproducers';rep.mkdir(parents=True,exist_ok=True)
   for x in failures:
    if 'source' in x:(rep/f"chain-{x['case']}.kru").write_text(x['source'])
  result={'oracle_compilers':args.compilers,'oracle_configurations':len(bins),'cases':args.cases,'passed':sum(isinstance(x,tuple) for x in rs),'quiet_nan_class':sum(x[2] for x in rs if isinstance(x,tuple)),'failures':failures}
  args.output.parent.mkdir(parents=True,exist_ok=True);args.output.write_text(json.dumps(result,indent=2)+'\n')
  print('R133 chained SSE2:',result['passed'],'/',args.cases,'passed; NaN class checks:',result['quiet_nan_class'],'failures:',len(failures))
  if failures:raise SystemExit(1)
if __name__=='__main__':main()
