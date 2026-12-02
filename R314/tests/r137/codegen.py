#!/usr/bin/env python3
"""Behavioral codegen regression: integer loops must not shuttle shifts/bitops through RAX.
Removing direct selection must fail these real emitted-instruction assertions.
"""
from pathlib import Path
import argparse,json,re,struct,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[2]
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--family',choices=['shift','bitwise','all'],default='all');ap.add_argument('--output',type=Path);a=ap.parse_args();rows=[]
 with tempfile.TemporaryDirectory(prefix='kru-r137-codegen-') as td:
  d=Path(td);src=d/'case.kru';out=d/'case.elf'
  cases=[]
  if a.family in ('shift','all'):
   for ty in ('i32','u32','i64','u64'):
    for op in ('<<','>>'):
     for dynamic in (False,True):
      count=f'(x&7{ty})' if dynamic else f'3{ty}'
      text=f'pub fn main(seed:{ty})->{ty}{{var x:=seed;var i:=0;while i<5{{x=(x{op}{count})^7{ty};i+=1}}ret x}}'
      cases.append((ty,op,dynamic,text))
  if a.family in ('bitwise','all'):
   for op in ('&','^','|'):
    for immediate in (False,True):
     rhs='123u64' if immediate else '(seed+cast<u64>(i))'
     cases.append(('u64',op,not immediate,f'pub fn main(seed:u64)->u64{{var x:=seed;var i:=0;while i<5{{x=(x{op}{rhs})+7u64;i+=1}}ret x}}'))
  for ty,op,dynamic,text in cases:
   src.write_text(text);p=subprocess.run([ROOT/'kru','fast-build',src,out],capture_output=True,timeout=10);assert p.returncode==0,p.stderr
   b=out.read_bytes();off=0x209+struct.unpack_from('<i',b,0x205)[0]
   dis=subprocess.check_output(['objdump','-D','-b','binary','-m','i386:x86-64',f'--start-address={off}',out],text=True)
   mnemonic=('shl' if op=='<<' else 'sar' if ty[0]=='i' else 'shr') if op in ('<<','>>') else {'&':'and','^':'xor','|':'or'}[op]
   relevant=[l for l in dis.splitlines() if re.search(r'\t'+mnemonic+r'\s',l)]
   assert relevant,(ty,op,dynamic,'operation missing',dis)
   assert any(not re.search(r',%[er]ax\b',l) for l in relevant),(ty,op,dynamic,'scratch-register lowering remains',relevant)
   rows.append({'type':ty,'op':op,'dynamic':dynamic,'elf_bytes':len(b),'instructions':relevant})
 result={'cases':len(rows),'results':rows,'failures':[]}
 if a.output:a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n')
 print(json.dumps(result))
if __name__=='__main__':main()
