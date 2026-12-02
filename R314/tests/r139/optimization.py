#!/usr/bin/env python3
"""Catches retained proven count-cast guards and missed wrapper inlining.
Real emitted HIR is checked; arbitrary casts must keep their guard CFG.
"""
from pathlib import Path
import argparse,json,os,struct,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[2]
FRONT=ROOT/'compiler/prebuilt/kru-source37.elf'
def records(b,owner=0):
 nf,n=struct.unpack_from('<II',b,8);off=16+nf*8;lo,count=struct.unpack_from('<HH',b,16+owner*8)
 return [b[off+i*8:off+(i+1)*8] for i in range(lo,lo+count)]
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--output',type=Path,default=ROOT/'evidence/r139/optimization.json');a=ap.parse_args();rows=[]
 with tempfile.TemporaryDirectory(prefix='kru-r139-opt-') as td:
  d=Path(td);src=d/'case.kru';hir=d/'case.hir';out=d/'case.elf'
  for w in (32,64):
   for kind in ('popcount','clz','ctz'):
    for target in ('i32','u32','i64','u64'):
     ty=f'u{w}';name=f'{kind}{w}';text=f'fn wrap(x:{ty})->{target}{{ret cast<{target}>({name}(x))}}pub fn main()->i32{{assert_equal(wrap(0{ty}),{w if kind!="popcount" else 0}{target});ret 0}}'
     raw=subprocess.run([FRONT,'--typed'],input=text.encode(),capture_output=True,check=True).stdout;r=records(raw,1)
     assert not any(v[0] in (7,8,17) for v in r),(name,target,'redundant checked-cast CFG retained',[v[0] for v in r])
     src.write_text(text);p=subprocess.run([ROOT/'kru','typed-hir',src,hir],capture_output=True);assert p.returncode==0,p.stderr
     nf=struct.unpack_from('<I',hir.read_bytes(),8)[0];mainr=records(hir.read_bytes(),nf-1)
     assert not any(v[0]==5 for v in mainr),(name,target,'wrapper call retained')
     assert any(v[0] in (52,53,54,55,56,57) for v in mainr),(name,target,'count missing from inlined caller')
     for mode,env in [('fast-build',{}),('fast-build',{'KRU_FUSED':'0'}),('build',{})]:
      p=subprocess.run([ROOT/'kru',mode,src,out],capture_output=True,env=os.environ|env);assert p.returncode==0,p.stderr
      p=subprocess.run([out],capture_output=True);assert p.returncode==0,(name,target,p.stderr)
     rows.append(dict(intrinsic=name,target=target,raw_opcodes=[v[0] for v in r],caller_inlined=True))
  # Removing a guard for byte swap or arbitrary input is a miscompile.
  for expr in ('x','bswap64(x)','popcount64(x)+4294967296u64'):
   text=f'fn wrap(x:u64)->u32{{ret cast<u32>({expr})}}pub fn main()->i32{{ret 0}}'
   b=subprocess.run([FRONT,'--typed'],input=text.encode(),capture_output=True,check=True).stdout
   assert any(r[0]==8 for r in records(b,1)),('missing guard',expr)
 result=dict(proven_profiles=rows,unproven_guards=3,native_executions=len(rows)*3,failures=[])
 a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result))
if __name__=='__main__':main()
