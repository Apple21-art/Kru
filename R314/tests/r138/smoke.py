#!/usr/bin/env python3
"""Eight new primitive semantics, native opcodes and tiny-wrapper inlining.
Missing native source support must fail compilation; incorrect zero/count/bswap
or accidental calls must fail runtime/IR checks.
"""
from pathlib import Path
import argparse,json,os,struct,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[2]
OPS={f'{kind}{w}':52+2*i+j for i,kind in enumerate(('popcount','clz','ctz','bswap')) for j,w in enumerate((32,64))}
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--output',type=Path,default=ROOT/'evidence/r138/smoke.json');a=ap.parse_args();checks=0;rows=[]
 with tempfile.TemporaryDirectory(prefix='kru-r138-smoke-') as td:
  d=Path(td);src=d/'case.kru';out=d/'case.elf';hir=d/'case.hir'
  for name,op in OPS.items():
   w=int(name[-2:]);ty=f'u{w}';mask=(1<<w)-1
   cases={'popcount':[(0,0),(mask,w),(1<<(w-1),1)],'clz':[(0,w),(1,w-1),(1<<(w-1),0)],'ctz':[(0,w),(1,0),(1<<(w-1),w-1)],'bswap':[(0,0),(1,1<<(w-8)),(mask,mask)]}[name[:-2]]
   statements=''.join(f'assert_equal(wrap({x}{ty}),{y}{ty});' for x,y in cases)
   src.write_text(f'fn wrap(x:{ty})->{ty}{{ret {name}(x)}}pub fn main()->i32{{{statements}ret 0}}')
   for mode,env in [('fast-build',{}),('fast-build',{'KRU_FUSED':'0'}),('build',{})]:
    p=subprocess.run([ROOT/'kru',mode,src,out],capture_output=True,env=os.environ|env,timeout=15);assert p.returncode==0,(name,mode,p.stderr)
    p=subprocess.run([out],capture_output=True,timeout=5);assert p.returncode==0,(name,mode,p.returncode,p.stderr);checks+=len(cases)
   p=subprocess.run([ROOT/'kru','typed-hir',src,hir],capture_output=True);assert p.returncode==0,p.stderr
   b=hir.read_bytes();nf,n=struct.unpack_from('<II',b,8);start=16+nf*8
   # main is final function; its new operations must survive inlining as
   # typed operations, rather than calls to a magic named library routine.
   lo,count=struct.unpack_from('<HH',b,16+(nf-1)*8);records=[b[start+j*8:start+(j+1)*8] for j in range(lo,lo+count)]
   assert any(r[0]==op for r in records),(name,'wrapper not inlined')
   assert all(r[2]==r[3] and r[4:]==bytes(4) for r in records if r[0]==op),(name,'noncanonical unary record')
   rows.append(dict(intrinsic=name,opcode=op,checks=len(cases)*3))
 result=dict(full_width_assertions=checks,profiles=rows,paths=['fused','standalone','linked'],failures=[])
 a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result))
if __name__=='__main__':main()
