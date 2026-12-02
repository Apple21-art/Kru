#!/usr/bin/env python3
"""Pair-return PHI trampolines retain their declared return shape and tags."""
import argparse, hashlib, json, tempfile
from pathlib import Path
from intrinsic import ROOT, OUT, build, wire, compile_source, execute, run

def case(count=1):
    funcs=[]; checks=[]
    types=[('u64','u64'),('i64','i64'),('u32','u32'),('i32','')]
    for i in range(count):
        low,ls=types[(i//4)%4];high,hs=types[i%4]
        funcs.append(('struct P@I@{a:@L@,b:@H@}\nfn f@I@(x:@L@)->P@I@{var e:@H@:=1@HS@;if x==0@LS@{e=2@HS@}if x!=1@LS@{if e<3@HS@{e=3@HS@}}let p:=P@I@{a:x,b:e};ret p}').replace('@I@',str(i)).replace('@L@',low).replace('@H@',high).replace('@LS@',ls).replace('@HS@',hs))
        for x,e in [(0,3),(1,1),(2,3),(9,3)]:
            checks.append(f'let p{i}_{x}:=f{i}({x}{ls});assert_equal(p{i}_{x}.a,{x}{ls});assert_equal(p{i}_{x}.b,{e}{hs});')
    # Main is intentionally small: calls keep every tested source function.
    mains=[]
    for i in range(count):
        mains.append(f'fn t{i}()->i32{{'+''.join(checks[4*i:4*i+4])+'ret 0}')
    main='pub fn main()->i32{'+''.join(f'assert_equal(t{i}(),0);' for i in range(count))+'ret 0}'
    return '\n'.join(funcs+mains+[main])

def main():
    ap=argparse.ArgumentParser();ap.add_argument('--no-build',action='store_true');args=ap.parse_args()
    if not args.no_build:build()
    results=[]
    with tempfile.TemporaryDirectory(prefix='kru-phi164-') as td:
        d=Path(td)
        for count in (1,16,38):
            source=case(count)
            h,s,m=wire(source)
            for mode in ('standalone','fused'):
                execute(compile_source(source,mode),d,f'pair-{count}-{mode}')
            results.append({'pair_functions':count,'carrier':h[:8].decode(),'source_sha256':hashlib.sha256(source.encode()).hexdigest()})
        source=(ROOT/'docs/evidence/r164/complex/compiler-phi-repro.kru').read_text()
        for mode in ('standalone','fused'):
            execute(compile_source(source,mode),d,'original-'+mode)
    report={'reproduction':'nested conditionals assign a mixed-scalar pair result; PHI trampoline follows actual RET2','cases':results,'executions':8,'original_complex_reproduction':'compiled and executed in both flows'}
    out=ROOT/'docs/evidence/r164/phi.json';out.write_text(json.dumps(report,indent=2)+'\n');print(json.dumps(report,indent=2))
if __name__=='__main__':main()
