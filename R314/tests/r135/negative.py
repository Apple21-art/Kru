#!/usr/bin/env python3
"""Fail-closed source and independently forged rotate HIR/Machine witnesses."""
from pathlib import Path
import argparse,json,struct,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[2]
SOURCE=ROOT/'compiler/prebuilt/kru-source37.elf';SSA=ROOT/'compiler/prebuilt/kru-ssa37.elf';MACHINE=ROOT/'compiler/prebuilt/kru-machine37.elf'
def proc(exe,b):return subprocess.run([exe]+(['--typed'] if exe==SOURCE else []),input=b,capture_output=True,timeout=5)
def reject(exe,b,label):
 p=proc(exe,b);assert p.returncode>0 and not p.stdout,(label,p.returncode,len(p.stdout))
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--output',type=Path);a=ap.parse_args();checks=0
 with tempfile.TemporaryDirectory(prefix='kru-r135-neg-') as td:
  d=Path(td);src=d/'bad.kru';out=d/'out';previous=b'PREVIOUS-OUTPUT'
  for name,ty in [('rotl32','u32'),('rotr32','u32'),('rotl64','u64'),('rotr64','u64')]:
   wrong=['i32','i64','u64'] if ty=='u32' else ['i32','i64','u32']
   cases=[f'pub fn main()->i32{{let v:={name}(1{t},2{ty});ret 0}}' for t in wrong]
   cases += [f'pub fn main()->i32{{let v:={name}(1{ty},2{t});ret 0}}' for t in wrong]
   cases += [f'pub fn main()->i32{{let v:={name}(1{ty});ret 0}}',f'pub fn main()->i32{{let v:={name}(1{ty},2{ty},3{ty});ret 0}}',f'fn {name}(x:{ty},n:{ty})->{ty}{{ret x}}pub fn main()->i32{{ret 0}}',f'pub fn main()->i32{{let {name}:=1{ty};ret 0}}',f'pub fn main()->i32{{let v:i32:={name}(1{ty},2{ty});ret 0}}']
   for text in cases:
    b=text.encode();reject(SOURCE,b,text);checks+=1;src.write_bytes(b)
    for mode in ('fast-build','build'):
     out.write_bytes(previous);p=subprocess.run([ROOT/'kru',mode,src,out],capture_output=True,timeout=8)
     assert p.returncode and out.read_bytes()==previous and not p.stdout,(name,mode,p.returncode);checks+=1
   text=f'fn calc(x:{ty},n:{ty})->{ty}{{ret {name}(x,n)}}pub fn main()->i32{{assert_equal(calc(1{ty},1{ty}),'+('2' if name.startswith('rotl') else str(1<<(int(ty[1:])-1)))+f'{ty});ret 0}}'
   h=proc(SOURCE,text.encode());assert h.returncode==0,h.stderr
   fn,n=struct.unpack_from('<II',h.stdout,8);base=16+fn*8;targets=[j for j in range(n) if 48<=h.stdout[base+j*8]<=51];assert len(targets)>=1
   loc=base+targets[0]*8;tag=h.stdout.index(b'KRHTYP59');owner=next(i for i in range(fn) if (lambda pair:pair[0]<=targets[0]<sum(pair))(struct.unpack_from('<HH',h.stdout,16+i*8)))
   for slot in (1,2,3):
    reg=h.stdout[loc+slot]
    for bad in range(5):
     if bad==({'u32':4,'u64':3}[ty]):continue
     b=bytearray(h.stdout);b[tag+16+fn+owner*256+reg]=bad;reject(SSA,b,('HIR tag',slot,bad));checks+=1
   b=bytearray(h.stdout);struct.pack_into('<I',b,loc+4,1);reject(SSA,b,'HIR reserved immediate');checks+=1
   b=bytearray(h.stdout[:base+n*8]);b[:8]=b'KRHIR037';reject(SSA,b,'untyped rotates');checks+=1
   # A correctly tagged but never defined register is still invalid.
   b=bytearray(h.stdout);b[loc+2]=253;b[tag+16+fn+owner*256+253]={'u32':4,'u64':3}[ty];reject(SSA,b,'undefined typed rotate input');checks+=1
   branch=f'fn calc(x:{ty},n:{ty},c:{ty})->{ty}{{var y:=0{ty};if c==0{ty}{{y={name}(x,n)}}ret y}}pub fn main()->i32{{ret 0}}'
   bh=proc(SOURCE,branch.encode());assert bh.returncode==0,bh.stderr
   bf,bn=struct.unpack_from('<II',bh.stdout,8);bb=16+bf*8;t=next(j for j in range(bn) if 48<=bh.stdout[bb+j*8]<=51);v=bh.stdout[bb+t*8+1]
   own=next(i for i in range(bf) if (lambda pair:pair[0]<=t<sum(pair))(struct.unpack_from('<HH',bh.stdout,16+i*8)))
   start,num=struct.unpack_from('<HH',bh.stdout,16+own*8);b=bytearray(bh.stdout)
   for j in range(start,start+num):
    if b[bb+j*8]==6:b[bb+j*8+1]=v
   reject(SSA,b,'rotate result does not dominate return');checks+=1
   s=proc(SSA,h.stdout);assert s.returncode==0,s.stderr;m=proc(SSA,s.stdout);assert m.returncode==0,m.stderr
   wire=m.stdout;assert wire[:8]==b'KRMACH62';fn,n=struct.unpack_from('<II',wire,8);base=16+fn*8;targets=[j for j in range(n) if 48<=wire[base+j*8]<=51];assert len(targets)>=1
   loc=base+targets[0]*8;tag=wire.index(b'KRMTYP62');owner=next(i for i in range(fn) if (lambda pair:pair[0]<=targets[0]<sum(pair))(struct.unpack_from('<HH',wire,16+i*8)))
   for slot in (1,2,3):
    reg=wire[loc+slot]
    for bad in range(5):
     if bad==({'u32':4,'u64':3}[ty]):continue
     b=bytearray(wire);b[tag+16+owner*273+17+reg]=bad;reject(MACHINE,b,('Machine tag',slot,bad));checks+=1
    b=bytearray(wire);b[loc+slot]=255;reject(MACHINE,b,('Machine register',slot));checks+=1
   b=bytearray(wire);struct.pack_into('<I',b,loc+4,1);reject(MACHINE,b,'Machine immediate');checks+=1
   b=bytearray(wire[:-fn]);b[:8]=b'KRMACH60';b[tag:tag+8]=b'KRMTYP60';reject(MACHINE,b,'legacy type contract');checks+=1
   b=bytearray(wire[:base+n*8]);b[:8]=b'KRMACH31';reject(MACHINE,b,'untyped machine rotates');checks+=1
 result={'fail_closed_checks':checks,'failures':[]}
 if a.output:a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n')
 print(json.dumps(result))
if __name__=='__main__':main()
