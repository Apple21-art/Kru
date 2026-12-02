#!/usr/bin/env python3
"""Complete-word native/model/GCC/Clang comparisons for unary bit operations.
C refs guard zero before builtin CLZ/CTZ.32-bit args may have dirty high words;
models and C explicitly mask to the operation's declared width.
"""
from pathlib import Path
import argparse,ctypes as C,json,mmap,random,re,struct,subprocess,tempfile
from smoke import OPS,ROOT
MASK64=(1<<64)-1
def model(name,x):
 w=int(name[-2:]);x&=(1<<w)-1;kind=name[:-2]
 if kind=='popcount':return x.bit_count()
 if kind=='clz':return w-x.bit_length()
 if kind=='ctz':return (x&-x).bit_length()-1 if x else w
 return int.from_bytes(x.to_bytes(w//8,'little'),'big')
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--quick',action='store_true');ap.add_argument('--output',type=Path,default=ROOT/'evidence/r138/values.json');a=ap.parse_args();rng=random.Random(1380138);pairs=compares=0;profiles=[];keep=[];versions={}
 with tempfile.TemporaryDirectory(prefix='kru-r138-values-') as td:
  d=Path(td)
  for name,op in OPS.items():
   w=int(name[-2:]);ty=f'u{w}';mask=(1<<w)-1;src=d/(name+'.kru');out=d/(name+'.elf')
   src.write_text(f'fn calc(x:{ty})->{ty}{{var y:=x;var i:=0;while i<1{{y={name}(y);i+=1}}ret y}}pub fn main(seed:{ty})->{ty}{{ret calc(seed)}}')
   subprocess.run([ROOT/'kru','fast-build',src,out],capture_output=True,check=True);image=out.read_bytes();off=0x209+struct.unpack_from('<i',image,0x205)[0]
   dis=subprocess.check_output(['objdump','-D','-b','binary','-m','i386:x86-64',f'--start-address={off}',out],text=True);target=re.search(r'\s(?:call|jmp)\s+(0x[0-9a-f]+)',dis);assert target,dis;off=int(target[1],16)
   mem=mmap.mmap(-1,len(image),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC);mem.write(image);keep.append(mem);native=C.CFUNCTYPE(C.c_uint64,C.c_uint64)(C.addressof(C.c_char.from_buffer(mem))+off)
   body=subprocess.check_output(['objdump','-D','-b','binary','-m','i386:x86-64',f'--start-address={off}',out],text=True);body=body[:re.search(r'\bret\b',body).end()]
   assert not re.search(r'\b(?:popcnt|lzcnt|tzcnt)\b',body),body
   c=d/(name+'.c');arg='(uint32_t)x' if w==32 else 'x';kind=name[:-2];suffix='' if w==32 else 'll'
   expr=f'__builtin_popcount{suffix}({arg})' if kind=='popcount' else f'({arg}?__builtin_{kind}{suffix}({arg}):{w})' if kind in ('clz','ctz') else f'__builtin_bswap{w}({arg})'
   ctext=f'#include <stdint.h>\nuint64_t kernel(uint64_t x){{return {expr};}}\n';c.write_text(ctext);refs={}
   for cc in (() if a.quick else ('gcc','clang')):
    versions[cc]=subprocess.check_output([cc,'--version'],text=True).splitlines()[0]
    for opt in ('-O0','-O2','-O3'):
     lib=d/(name+cc+opt+'.so');subprocess.run([cc,opt,'-shared','-fPIC',c,'-o',lib],capture_output=True,check=True);dll=C.CDLL(str(lib));keep.append(dll);f=dll.kernel;f.argtypes=[C.c_uint64];f.restype=C.c_uint64;refs[cc+opt]=f
   xs=[0,1,mask,1<<(w-1),(1<<(w-1))-1]+[1<<i for i in range(w)]+[mask^(1<<i) for i in range(w)]+[rng.getrandbits(w) for _ in range(64 if a.quick else 2048)]
   if not a.quick:
    xs+=list(range(1<<16))
    if w==64:xs += [x<<48 for x in range(1<<16)]
   if w==32:xs += [(rng.getrandbits(32)<<32)|x for x in (0,1,mask,1<<31) for _ in range(16)]
   before=pairs
   for x in xs:
    want=model(name,x);got=native(x);assert got==want,(name,x,got,want);pairs+=1
    for label,f in refs.items():assert f(x)==got,(name,label,x,f(x),got);compares+=1
   profiles.append(dict(intrinsic=name,full_width_results=pairs-before,elf_bytes=len(image),optional_cpu_mnemonics=False,reference_c=ctext))
 result=dict(native_full_word_results=pairs,gcc_clang_comparisons=compares,compiler_configurations=0 if a.quick else 6,compilers=versions,profiles=profiles,seed=1380138,failures=[],scope='typed reachable native helper; zero/all-ones/powers and complements/random words; full run exhausts low16-bit inputs and top16-bit inputs on64-bit forms;32-bit dirty upper arguments checked; not exhaustive32/64-bit input spaces')
 a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result))
if __name__=='__main__':main()
