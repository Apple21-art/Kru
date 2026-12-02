#!/usr/bin/env python3
"""Forged unary-carrier contracts/types/definitions must fail closed.
A canonical bit op repeats its one input ID in both source fields. Tags are
mandatory even for otherwise legal scratch slots; legacy contracts reject.
"""
from pathlib import Path
import argparse,json,struct,subprocess,tempfile
from smoke import OPS,ROOT
SOURCE=ROOT/'compiler/prebuilt/kru-source37.elf';SSA=ROOT/'compiler/prebuilt/kru-ssa37.elf';MACHINE=ROOT/'compiler/prebuilt/kru-machine37.elf'
def run(exe,b):return subprocess.run([exe]+(['--typed'] if exe==SOURCE else []),input=b,capture_output=True,timeout=5)
def reject(exe,b,label):
 p=run(exe,b);assert p.returncode>0 and not p.stdout,(label,p.returncode,len(p.stdout),p.stderr)
def locate(b,op):
 nf,n=struct.unpack_from('<II',b,8);base=16+nf*8;j=next(i for i in range(n) if b[base+i*8]==op);loc=base+j*8
 owner=next(i for i in range(nf) if (lambda pair:pair[0]<=j<sum(pair))(struct.unpack_from('<HH',b,16+i*8)))
 return nf,n,base,j,loc,owner

def main():
 ap=argparse.ArgumentParser();ap.add_argument('--output',type=Path,default=ROOT/'evidence/r138/negative.json');a=ap.parse_args();checks=0
 with tempfile.TemporaryDirectory(prefix='kru-r138-negative-') as td:
  d=Path(td);src=d/'case.kru';out=d/'out'
  for name,op in OPS.items():
   w=int(name[-2:]);ty=f'u{w}';tag=4 if w==32 else 3;other='u64' if w==32 else 'u32'
   cases=[f'pub fn main()->i32{{let x:={name}(1{wrong});ret 0}}' for wrong in ('i32','i64',other)]
   cases += [f'pub fn main()->i32{{let x:={name}();ret 0}}',f'pub fn main()->i32{{let x:={name}(1{ty},2{ty});ret 0}}',f'fn {name}(x:{ty})->{ty}{{ret x}}pub fn main()->i32{{ret 0}}',f'pub fn main()->i32{{let {name}:=1;ret 0}}',f'pub fn main()->i32{{let x:i32:={name}(1{ty});ret 0}}']
   for text in cases:
    reject(SOURCE,text.encode(),text);checks+=1;src.write_text(text)
    for mode in ('fast-build','build'):
     out.write_bytes(b'PREVIOUS-OUTPUT');p=subprocess.run([ROOT/'kru',mode,src,out],capture_output=True,timeout=8)
     assert p.returncode>0 and out.read_bytes()==b'PREVIOUS-OUTPUT' and not p.stdout,(name,mode);checks+=1
   text=f'fn calc(x:{ty})->{ty}{{ret {name}(x)}}pub fn main()->i32{{ret 0}}';h=run(SOURCE,text.encode());assert h.returncode==0,h.stderr
   nf,n,base,j,loc,owner=locate(h.stdout,op);typeoff=h.stdout.index(b'KRHTYP59')+16+nf+owner*256
   for slot in (1,2):
    reg=h.stdout[loc+slot]
    for bad in range(5):
     if bad==tag:continue
     b=bytearray(h.stdout);b[typeoff+reg]=bad;reject(SSA,b,('HIR tag',name,slot,bad));checks+=1
   b=bytearray(h.stdout);b[loc+3]=253;b[typeoff+253]=tag;reject(SSA,b,'HIR nonidentical carrier');checks+=1
   b=bytearray(h.stdout);b[loc+2]=b[loc+3]=253;b[typeoff+253]=tag;reject(SSA,b,'HIR undefined duplicated input');checks+=1
   b=bytearray(h.stdout);struct.pack_into('<I',b,loc+4,1);reject(SSA,b,'HIR reserved immediate');checks+=1
   b=bytearray(h.stdout[:base+n*8]);b[:8]=b'KRHIR037';reject(SSA,b,'untyped HIR');checks+=1
   branch=f'fn calc(x:{ty},c:{ty})->{ty}{{var y:=0{ty};if c==0{ty}{{y={name}(x)}}ret y}}pub fn main()->i32{{ret 0}}';bh=run(SOURCE,branch.encode());assert bh.returncode==0,bh.stderr
   bf,bn,bb,bj,bl,bo=locate(bh.stdout,op);v=bh.stdout[bl+1];start,count=struct.unpack_from('<HH',bh.stdout,16+bo*8);b=bytearray(bh.stdout)
   for i in range(start,start+count):
    if b[bb+i*8]==6:b[bb+i*8+1]=v
   reject(SSA,b,'non-dominating bit-operation result');checks+=1
   s=run(SSA,h.stdout);assert s.returncode==0,s.stderr;m=run(SSA,s.stdout);assert m.returncode==0,m.stderr
   wire=m.stdout;assert wire[:8]==b'KRMACH62';nf,n,base,j,loc,owner=locate(wire,op);typebase=wire.index(b'KRMTYP62');typeoff=typebase+16+owner*273+17
   for slot in (1,2):
    reg=wire[loc+slot]
    for bad in range(5):
     if bad==tag:continue
     b=bytearray(wire);b[typeoff+reg]=bad;reject(MACHINE,b,('Machine tag',name,slot,bad));checks+=1
   for slot in (1,2,3):
    b=bytearray(wire);b[loc+slot]=255;reject(MACHINE,b,'invalid vreg');checks+=1
   b=bytearray(wire);b[loc+3]=253;b[typeoff+253]=tag;reject(MACHINE,b,'Machine nonidentical carrier');checks+=1
   b=bytearray(wire);b[loc+2]=b[loc+3]=253;b[typeoff+253]=tag;reject(MACHINE,b,'Machine undefined duplicated input');checks+=1
   b=bytearray(wire);struct.pack_into('<I',b,loc+4,1);reject(MACHINE,b,'Machine reserved immediate');checks+=1
   b=bytearray(wire[:-nf]);b[:8]=b'KRMACH60';b[typebase:typebase+8]=b'KRMTYP60';reject(MACHINE,b,'legacy typed contract');checks+=1
   b=bytearray(wire[:base+n*8]);b[:8]=b'KRMACH31';reject(MACHINE,b,'untyped Machine');checks+=1
 result=dict(fail_closed_checks=checks,failures=[],scope='source arity/types/reservation and preserved previous CLI output; independently forged HIR/Machine tags, canonical source identity, zero immediate, definition/dominance and unsupported contract probes')
 a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result))
if __name__=='__main__':main()
