#!/usr/bin/env python3
"""Dead shift outputs must not overwrite co-colored live operands.
Shifts remain effectful because invalid counts panic; test valid dead outputs
separately from the invalid dead-output cases in contexts.py.
"""
from pathlib import Path
import argparse,json,os,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[2]
def norm(v,ty):
 w=int(ty[1:]);v&=(1<<w)-1
 return v-(1<<w) if ty[0]=='i' and v>>(w-1) else v
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--output',type=Path,default=ROOT/'evidence/r137/dead_shifts.json');a=ap.parse_args();checks=programs=0
 with tempfile.TemporaryDirectory(prefix='kru-r137-dead-') as td:
  src=Path(td)/'case.kru';out=src.with_suffix('.elf')
  for ty in ('i32','u32','i64','u64'):
   w=int(ty[1:])
   for op in ('<<','>>'):
    cases=[(norm(x,ty),n) for x in (0,1,7,-1,1<<(w-1)) for n in (0,1,w-1)]
    for start in range(0,len(cases),3):
     batch=cases[start:start+3]
     assertions=''.join(f'assert_equal(keep({x}{ty},{n}{ty}),{x}{ty});assert_equal(count({x}{ty},{n}{ty}),{norm(x+n,ty)}{ty});' for x,n in batch)
     text=f'fn keep(x:{ty},n:{ty})->{ty}{{let unused:=x{op}n;ret x}}fn count(x:{ty},n:{ty})->{ty}{{let unused:=n{op}n;ret x+n}}pub fn main()->i32{{{assertions}ret 0}}';src.write_text(text);programs+=1
     for mode,env in [('fast-build',{}),('fast-build',{'KRU_FUSED':'0'}),('build',{})]:
      p=subprocess.run([ROOT/'kru',mode,src,out],env=os.environ|env,capture_output=True,timeout=10);assert p.returncode==0,(ty,op,mode,p.stderr)
      p=subprocess.run([out],capture_output=True,timeout=5);assert p.returncode==0,(ty,op,mode,'dead output overwrote live value',p.returncode,p.stderr)
      checks+=len(batch)*2
 result=dict(source_programs=programs,full_width_assertions=checks,paths=['fused','standalone','linked'],failures=[])
 a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result))
if __name__=='__main__':main()
