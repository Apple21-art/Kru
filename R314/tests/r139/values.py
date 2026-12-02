#!/usr/bin/env python3
"""Independent complete-word oracle for all24 count-cast type combinations
and six existing library wrappers, including canonical upper bits.
"""
from pathlib import Path
import argparse,ctypes as C,json,mmap,random,struct,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[2]
def model(kind,x,w):
 x&=(1<<w)-1
 if kind=='popcount':return x.bit_count()
 if kind=='clz':return w-x.bit_length()
 return (x&-x).bit_length()-1 if x else w

def main():
 ap=argparse.ArgumentParser();ap.add_argument('--quick',action='store_true');ap.add_argument('--output',type=Path,default=ROOT/'evidence/r139/values.json');a=ap.parse_args();rng=random.Random(1390139);results=comparisons=0;rows=[];keep=[];versions={}
 with tempfile.TemporaryDirectory(prefix='kru-r139-values-') as td:
  d=Path(td)
  for w in (32,64):
   ty=f'u{w}';mask=(1<<w)-1
   for kind in ('popcount','clz','ctz'):
    suffix='' if w==32 else 'll';arg='(uint32_t)x' if w==32 else 'x';expr=f'__builtin_popcount{suffix}({arg})' if kind=='popcount' else f'({arg}?__builtin_{kind}{suffix}({arg}):{w})'
    c=d/'ref.c';c.write_text('#include <stdint.h>\nuint64_t kernel(uint64_t x){return '+expr+';}\n');refs={}
    for cc in (() if a.quick else ('gcc','clang')):
     versions[cc]=subprocess.check_output([cc,'--version'],text=True).splitlines()[0]
     for opt in ('-O0','-O2','-O3'):
      lib=d/(kind+ty+cc+opt+'.so');subprocess.run([cc,opt,'-shared','-fPIC',c,'-o',lib],capture_output=True,check=True);dll=C.CDLL(str(lib));keep.append(dll);f=dll.kernel;f.argtypes=[C.c_uint64];f.restype=C.c_uint64;refs[cc+opt]=f
    xs=[0,1,mask,1<<(w-1),(1<<(w-1))-1]+[1<<i for i in range(w)]+[mask^(1<<i) for i in range(w)]+[rng.getrandbits(w) for _ in range(64 if a.quick else 2048)]
    if not a.quick:
     xs+=list(range(65536))
     if w==64:xs += [x<<48 for x in range(65536)]
    if w==32:xs += [(rng.getrandbits(32)<<32)|x for x in (0,1,mask,1<<31) for _ in range(16)]
    for target in ('i32','u32','i64','u64','library-u32'):
     rt=target.removeprefix('library-');text=f'pub fn main(seed:{ty})->{rt}{{ret cast<{rt}>({kind}{w}(seed))}}'
     if target.startswith('library'):text=f'use std::math::{ty}::bitops::{kind} as operation;\npub fn main(seed:{ty})->u32{{ret operation(seed)}}'
     src=d/'case.kru';src.write_text(text);out=d/'case.elf';subprocess.run([ROOT/'kru','fast-build',src,out],capture_output=True,check=True)
     b=out.read_bytes();off=0x209+struct.unpack_from('<i',b,0x205)[0];mem=mmap.mmap(-1,len(b),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC);mem.write(b);keep.append(mem);f=C.CFUNCTYPE(C.c_uint64,C.c_uint64)(C.addressof(C.c_char.from_buffer(mem))+off)
     for x in xs:
      want=model(kind,x,w);got=f(x);assert got==want,(kind,w,target,x,got,want);results+=1
      for label,ref in refs.items():assert got==ref(x),(kind,w,target,label,x,got,ref(x));comparisons+=1
     rows.append(dict(intrinsic=kind+str(w),target=target,full_word_values=len(xs),elf_bytes=len(b)))
 result=dict(native_full_word_results=results,gcc_clang_comparisons=comparisons,compiler_configurations=0 if a.quick else 6,compilers=versions,seed=1390139,profiles=rows,failures=[],scope='all24 count-cast combinations plus six unchanged library wrappers; zero/ones/powers/complements/random, low16 exhaustive and high16 on64-bit, dirty high32 args; complete canonical return bits; not exhaustive32/64-bit input spaces')
 a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result))
if __name__=='__main__':main()
