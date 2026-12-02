#!/usr/bin/env python3
"""Codegen regressions for reload-free immediate compares and redundant copies."""
from pathlib import Path
import argparse,json,re,struct,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[2]
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--output',type=Path);a=ap.parse_args();rows=[]
 with tempfile.TemporaryDirectory(prefix='kru-r136-codegen-') as td:
  d=Path(td);src=d/'case.kru';out=d/'case.elf'
  # Returned booleans and branch-only booleans must both use correct widths.
  for ty in ('i32','i64','u32','u64'):
   for mode in ('return','branch'):
    expr=f'ret cast<i32>(x<123{ty})' if mode=='return' else f'if x<123{ty}{{ret 1}}ret 0'
    # Boolean HIR uses the compiler's scalar representation; return i32 explicitly.
    src.write_text(f'fn cmp(x:{ty})->i32{{{expr}}}pub fn main()->i32{{ret cmp(7{ty})-1}}')
    p=subprocess.run([ROOT/'kru','fast-build',src,out],capture_output=True);assert p.returncode==0,(ty,mode,p.stderr)
    p=subprocess.run([out],capture_output=True);assert p.returncode==0,(ty,mode,p.returncode)
    image=out.read_bytes();off=0x209+struct.unpack_from('<i',image,0x205)[0]
    dis=subprocess.check_output(['objdump','-D','-b','binary','-m','i386:x86-64',f'--start-address={off}',out],text=True)
    # The baseline materializes the bound in RCX for 64-bit LT families.
    assert not re.search(r'\bmov\s+\$0x7b,%rcx',dis),(ty,mode,'constant bound is reloaded',dis)
    rows.append({'type':ty,'mode':mode,'elf_bytes':len(image)})
  src.write_text('pub fn main(seed:u32)->u32{var x:=seed;var i:=0;while i<10000{let n:=(x^cast<u32>(i))&31u32;x=rotl32(x,n)^1234567u32;i+=1}ret x}')
  subprocess.run([ROOT/'kru','fast-build',src,out],capture_output=True,check=True)
  image=out.read_bytes();off=0x209+struct.unpack_from('<i',image,0x205)[0]
  dis=subprocess.check_output(['objdump','-D','-b','binary','-m','i386:x86-64',f'--start-address={off}',out],text=True)
  ins=[line.split('\t')[-1].strip() for line in dis.splitlines() if '\t' in line]
  for first,second in zip(ins,ins[1:]):
   m=re.search(r'mov\s+(%[a-z0-9]+),%rax$',first)
   if m:assert not re.search(r'mov\s+%rax,'+re.escape(m.group(1))+r'$',second),('redundant copy-chain round trip',first,second)
  rows.append({'type':'u32','mode':'copy_chain_loop','elf_bytes':len(image)})
 result={'cases':len(rows),'results':rows,'failures':[]}
 if a.output:a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n')
 print(json.dumps(result))
if __name__=='__main__':main()
