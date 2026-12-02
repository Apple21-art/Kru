#!/usr/bin/env python3
"""Compact R289 ELF offset oracle for large GPR/XMM native SSA Machine CFGs."""
from __future__ import annotations
import sys,struct,subprocess,tempfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools/experimental/r287'))
sys.path.insert(0,str(ROOT/'tools/experimental/r285'))
from test_four_rhs import fixture
from test_liveness import invoke_elf
OLD=ROOT/'tools/experimental/r287/kru-ssa-machine-r287'
NEW=ROOT/'tools/experimental/r289/kru-ssa-machine-r289'
count=0

def ck(pred,desc):
 global count
 count+=1
 if not pred: raise AssertionError(desc)

def call(tool,raw):return subprocess.run([str(tool)],input=raw,capture_output=True,timeout=20)

def main():
 with tempfile.TemporaryDirectory(prefix='kru289compact_') as d:
  for bank in (1,2):
   for n in (5,16,64,128,256):
    for pattern in (0,1,2,3,4,5):
     for branch in (0,1):
      data,want=fixture(n,bank,branch,pattern,5 if bank==1 else 1.5)
      a,b=call(OLD,data),call(NEW,data)
      ck(a.returncode==b.returncode==0,('conversion failed',bank,n,pattern,branch))
      ck(len(a.stdout)-len(b.stdout)==3840,('size difference',bank,n,pattern,branch))
      ck(a.stdout[4096:]==b.stdout[256:],('machine bytes changed',bank,n,pattern,branch))
      r=invoke_elf(b.stdout,d)
      ck(r==want,('execution mismatch',bank,n,pattern,branch,r,want))
      ck(b.stdout[:4]==b'\x7fELF' and struct.unpack_from('<Q',b.stdout,24)[0]==0x400100,('ELF entry mismatch',bank,n))
  raw,_=fixture(32,1,1,4,5)
  for label,data in [('empty',b''),('truncated',raw[:-1]),('bad magic',b'X'+raw[1:]),('extra trailing',raw+b'X')]:
   q=call(NEW,data)
   ck(q.returncode==64 and q.stdout==b'',('malformed packet emitted ELF',label))
 print(f'R289 compact ELF differential: {count} assertions passed; 120 GPR/XMM machine programs')

if __name__=='__main__':main()
