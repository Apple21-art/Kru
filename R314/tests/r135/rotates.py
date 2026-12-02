#!/usr/bin/env python3
"""Full-width native rotate checks; one operation observed per call."""
from pathlib import Path
import re,argparse,ctypes as C,json,mmap,random,struct,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[2]
def model(x,n,w,left):
 mask=(1<<w)-1;n%=w;x&=mask
 return ((x<<n)|(x>>((w-n)%w)))&mask if left else ((x>>n)|(x<<((w-n)%w)))&mask
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--quick',action='store_true');ap.add_argument('--output',type=Path);a=ap.parse_args();r=random.Random(135);checks=0;programs=0
 with tempfile.TemporaryDirectory(prefix='kru-r135-rotate-') as td:
  d=Path(td)
  for w in (32,64):
   ty=f'u{w}';mask=(1<<w)-1
   for left in (True,False):
    name=('rotl' if left else 'rotr')+str(w)
    # Cover dynamic, immutable immediate and a mutable loop-carried count.
    counts=[None,0,1,w-1,w,w+1,mask]
    if not a.quick:counts+=list(range(2,w-1))
    for count in counts:
     expr=f'{name}(x,n)' if count is None else f'{name}(x,{count}{ty})'
     src=d/'test.kru';out=d/'test.elf';src.write_text(f'fn calc(x:{ty},n:{ty})->{ty}{{var y:=x;var i:=0;while i<1{{y={expr};i+=1}}ret y}} pub fn main(seed:{ty})->{ty}{{ret calc(seed,seed)}}')
     p=subprocess.run([ROOT/'kru','fast-build',src,out],capture_output=True,timeout=8)
     assert p.returncode==0,(name,count,p.stderr.decode())
     image=out.read_bytes();off=0x209+struct.unpack_from('<i',image,0x205)[0]
     dis=subprocess.check_output(['objdump','-D','-b','binary','-m','i386:x86-64',f'--start-address={off}',out],text=True)
     target=re.search(r'\s(?:call|jmp)\s+(0x[0-9a-f]+)',dis)
     assert target,dis
     off=int(target.group(1),16)
     if count is None or count%w:assert any(('\trol' if left else '\tror') in l for l in dis.splitlines()),(name,count,dis)
     mem=mmap.mmap(-1,len(image),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC);mem.write(image)
     cty=C.c_uint32 if w==32 else C.c_uint64;fn=C.CFUNCTYPE(cty,cty,cty)(C.addressof(C.c_char.from_buffer(mem))+off)
     values=[0,1,mask,1<<(w-1),(1<<(w-1))-1,0x123456789abcdef&mask]+[r.getrandbits(w) for _ in range(32 if a.quick else 256)]
     ns=list(range(w*2+1))+[mask,mask-1,1<<(w-1)]+[r.getrandbits(w) for _ in range(8 if a.quick else 32)] if count is None else [count]
     for x in values:
      for n in ns:
       want=model(x,n,w,left);got=fn(x,n);assert got==want,(name,count,x,n,got,want);checks+=1
     del fn;mem.close();programs+=1
 result={'native_programs':programs,'full_width_checks':checks,'failures':[],'seed':135}
 if a.output:a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n')
 print(json.dumps(result))
if __name__=='__main__':main()
