#!/usr/bin/env python3
"""Exact-word shift/bitwise comparisons with independent unsigned C references.
Signed arithmetic-right reference uses explicit unsigned sign fill, avoiding
implementation-defined negative shifts and signed-left-shift overflow.
"""
from pathlib import Path
import argparse,ctypes as C,json,mmap,random,re,struct,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[2]
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--output',type=Path,default=ROOT/'evidence/r137/differential.json');a=ap.parse_args();rng=random.Random(1370137);checks=pairs=0;versions={};keep=[];profiles=[]
 with tempfile.TemporaryDirectory(prefix='kru-r137-diff-') as td:
  d=Path(td)
  kinds=[(ty,op) for ty in ('i32','u32','i64','u64') for op in ('<<','>>')]+[('u64',op) for op in ('&','^','|')]
  for index,(ty,op) in enumerate(kinds):
   w=int(ty[1:]);mask=(1<<w)-1;src=d/'case.kru';out=d/'case.elf'
   src.write_text(f'fn calc(x:{ty},n:{ty})->{ty}{{var y:=x;var i:=0;while i<1{{y=y{op}n;i+=1}}ret y}}pub fn main(seed:{ty})->{ty}{{ret calc(seed,0{ty})}}')
   subprocess.run([ROOT/'kru','fast-build',src,out],capture_output=True,check=True);image=out.read_bytes();off=0x209+struct.unpack_from('<i',image,0x205)[0]
   dis=subprocess.check_output(['objdump','-D','-b','binary','-m','i386:x86-64',f'--start-address={off}',out],text=True);target=re.search(r'\s(?:call|jmp)\s+(0x[0-9a-f]+)',dis);assert target,dis;off=int(target[1],16)
   mem=mmap.mmap(-1,len(image),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC);mem.write(image);keep.append(mem);ct=C.c_uint32 if w==32 else C.c_uint64;native=C.CFUNCTYPE(ct,ct,ct)(C.addressof(C.c_char.from_buffer(mem))+off)
   c=d/'ref.c';expression=f'(x{op}n)&mask'
   if op=='>>' and ty[0]=='i':expression=f'(n==0 ? x : ((x>>n)|((UINT64_C(0)-(x>>{w-1}))<<({w}-n))))&mask'
   c.write_text(f'#include <stdint.h>\nuint64_t kernel(uint64_t x,uint64_t n){{const uint64_t mask=UINT64_C({mask});x&=mask;return {expression};}}\n')
   refs={}
   for cc in ('gcc','clang'):
    versions[cc]=subprocess.check_output([cc,'--version'],text=True).splitlines()[0]
    for opt in ('-O0','-O2','-O3'):
     lib=d/(str(index)+cc+opt+'.so');subprocess.run([cc,opt,'-shared','-fPIC',c,'-o',lib],capture_output=True,check=True);dll=C.CDLL(str(lib));keep.append(dll);f=dll.kernel;f.argtypes=[C.c_uint64,C.c_uint64];f.restype=C.c_uint64;refs[cc+opt]=f
   xs=[0,1,mask,1<<(w-1),(1<<(w-1))-1]+[1<<bit for bit in range(w)]+[rng.getrandbits(w) for _ in range(256)]
   ns=list(range(w)) if op in ('<<','>>') else [0,1,mask,1<<63,(1<<63)-1]+[rng.getrandbits(w) for _ in range(96)]
   before=pairs
   for x in xs:
    for n in ns:
     if op=='<<':want=x<<n
     elif op=='>>':want=(x-(1<<w) if ty[0]=='i' and x>>(w-1) else x)>>n
     elif op=='&':want=x&n
     elif op=='^':want=x^n
     else:want=x|n
     want&=mask;got=native(x,n);assert got==want,(ty,op,x,n,got,want);pairs+=1
     for label,f in refs.items():assert f(x,n)==got,(ty,op,label,x,n);checks+=1
   profiles.append(dict(type=ty,op=op,full_width_results=pairs-before))
 result=dict(native_full_width_results=pairs,reference_comparisons=checks,configurations=6,compilers=versions,profiles=profiles,seed=1370137,failures=[],scope='valid counts only; unsigned C arithmetic with explicit sign fill for SAR; reachable native two-argument helper via SysV; other tests cover invalid counts, aliases, spills and call execution')
 a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result))
if __name__=='__main__':main()
