#!/usr/bin/env python3
"""Catches predecessor loss/reordering and a regressed SSA storage budget.
Feeds identical typed HIR to an independent previous stage and current stage,
requiring identical canonical SSA and lowered Machine IR bytes.
"""
from pathlib import Path
import argparse,hashlib,json,struct,subprocess,importlib.util
ROOT=Path(__file__).resolve().parents[2]
def loadmem(p):
 b=p.read_bytes();off=struct.unpack_from('<Q',b,32)[0];sz,n=struct.unpack_from('<HH',b,54)
 return sum(struct.unpack_from('<Q',b,off+i*sz+40)[0] for i in range(n) if struct.unpack_from('<I',b,off+i*sz)[0]==1)
def invoke(exe,b):
 p=subprocess.run([exe],input=b,capture_output=True,timeout=10);assert p.returncode==0,(exe,p.stderr);return p.stdout
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--baseline',type=Path,required=True);ap.add_argument('--cases',type=int,default=300);ap.add_argument('--output',type=Path,default=ROOT/'evidence/r139/graph_storage.json');a=ap.parse_args();current=ROOT/'compiler/prebuilt/kru-ssa37.elf'
 oldmem=loadmem(a.baseline);newmem=loadmem(current)
 assert newmem<=oldmem-225000,('SSA writable storage not reduced by predecessor bitset',oldmem,newmem)
 for i in range(a.cases):
  ty=('i32','u32','i64','u64')[i%4];k=i%19+1;n=i%7+1
  body=[f'var y:=x;var z:=x^7{ty};var j:=0;']
  for v in range(n):body.append(f'if (y&1{ty})==0{ty}{{y+=z;z^={v+3}{ty}}}else{{y^=z;z+={v+5}{ty}}}')
  body.append(f'while j<{k}{{y=y*3{ty}+z;if (y&2{ty})==0{ty}{{z+=y}}else{{z^=y}}j+=1}}ret y^z')
  text=f'fn calc(x:{ty})->{ty}{{'+''.join(body)+f'}}pub fn main(seed:{ty})->{ty}{{ret calc(seed)}}'
  p=subprocess.run([ROOT/'compiler/prebuilt/kru-source37.elf','--typed'],input=text.encode(),capture_output=True,check=True);h=p.stdout
  old=invoke(a.baseline,h);new=invoke(current,h);assert new==old,('canonical SSA changed',i)
  assert invoke(current,new)==invoke(a.baseline,old),('Machine IR changed',i)
 # Include the global must-fact consumer, not merely graph construction.
 spec=importlib.util.spec_from_file_location('facts',ROOT/'tests/r82/cfg_oracle.py');facts=importlib.util.module_from_spec(spec);spec.loader.exec_module(facts)
 factcases=0
 for ty in ('i32','u32','i64','u64'):
  for kind in facts.KINDS:
   text,_=facts.source(ty,kind);h=subprocess.run([ROOT/'compiler/prebuilt/kru-source37.elf','--typed'],input=text.encode(),capture_output=True,check=True).stdout
   old=invoke(a.baseline,h);new=invoke(current,h);assert old==new,('CFG fact SSA changed',ty,kind)
   assert invoke(a.baseline,old)==invoke(current,new),('CFG fact Machine changed',ty,kind);factcases+=1
 result=dict(cfg_fact_cases=factcases,canonical_cfg_cases=a.cases,ssa_load_virtual_bytes_before=oldmem,ssa_load_virtual_bytes_after=newmem,virtual_bytes_saved=oldmem-newmem,baseline_sha256=hashlib.sha256(a.baseline.read_bytes()).hexdigest(),failures=[],scope='complete canonical SSA/Machine byte equivalence on generated mutable integer branches/loops; load virtual reservation is not measured RSS')
 a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result))
if __name__=='__main__':main()
