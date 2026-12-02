#!/usr/bin/env python3
"""Direct full-width comparisons against GCC/Clang at O0/O2/O3.
C expressions mask both shift counts to avoid width-sized-shift UB.
"""
from pathlib import Path
import argparse,ctypes as C,json,mmap,random,re,struct,subprocess,tempfile
from rotates import model
ROOT=Path(__file__).resolve().parents[2]
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--output',type=Path,default=ROOT/'evidence/r135/differential.json');a=ap.parse_args();rng=random.Random(1350135);checks=0;pairs=0;keep=[];versions={}
 with tempfile.TemporaryDirectory(prefix='kru-r135-diff-') as td:
  d=Path(td)
  for w in (32,64):
   ty=f'u{w}';mask=(1<<w)-1;ct=C.c_uint32 if w==32 else C.c_uint64
   for left in (True,False):
    name=('rotl' if left else 'rotr')+str(w);src=d/(name+'.kru');out=d/(name+'.elf')
    src.write_text(f'fn calc(x:{ty},n:{ty})->{ty}{{var y:=x;var i:=0;while i<1{{y={name}(y,n);i+=1}}ret y}}pub fn main(seed:{ty})->{ty}{{ret calc(seed,seed)}}')
    subprocess.run([ROOT/'kru','fast-build',src,out],capture_output=True,check=True,timeout=8);image=out.read_bytes();entry=0x209+struct.unpack_from('<i',image,0x205)[0]
    dis=subprocess.check_output(['objdump','-D','-b','binary','-m','i386:x86-64',f'--start-address={entry}',out],text=True);target=re.search(r'\s(?:call|jmp)\s+(0x[0-9a-f]+)',dis);assert target,dis;off=int(target.group(1),16)
    mem=mmap.mmap(-1,len(image),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC);mem.write(image);keep.append(mem);native=C.CFUNCTYPE(ct,ct,ct)(C.addressof(C.c_char.from_buffer(mem))+off)
    refs={};expr=f'(x<<n)|(x>>((0u-n)&{w-1}u))' if left else f'(x>>n)|(x<<((0u-n)&{w-1}u))'
    c=d/(name+'.c');c.write_text(f'#include <stdint.h>\nuint{w}_t rotate(uint{w}_t x,uint{w}_t n){{n&={w-1}u;return {expr};}}\n')
    for cc in ('gcc','clang'):
     versions[cc]=subprocess.check_output([cc,'--version'],text=True).splitlines()[0]
     for opt in ('-O0','-O2','-O3'):
      lib=d/(name+cc+opt+'.so');p=subprocess.run([cc,opt,'-shared','-fPIC',c,'-o',lib],capture_output=True,timeout=15);assert p.returncode==0,p.stderr
      dll=C.CDLL(str(lib));keep.append(dll);f=dll.rotate;f.argtypes=[ct,ct];f.restype=ct;refs[cc+opt]=f
    xs=[0,1,mask,1<<(w-1),(1<<(w-1))-1]+[1<<bit for bit in range(w)]+[rng.getrandbits(w) for _ in range(256)]
    ns=list(range(w*2+1))+[mask,mask-1,1<<(w-1)]+[rng.getrandbits(w) for _ in range(32)]
    for x in xs:
     for n in ns:
      want=model(x,n,w,left);got=native(x,n);assert got==want,(name,x,n,got,want);pairs+=1
      for label,f in refs.items():assert f(x,n)==got,(name,label,x,n);checks+=1
 result={'independent_compiler_configurations':6,'compilers':versions,'native_full_width_results':pairs,'reference_comparisons':checks,'seed':1350135,'failures':[],'method':'native function called directly through SysV; C modulo-safe shifts, exact Python integer model; both directions and both widths'}
 a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result))
if __name__=='__main__':main()
