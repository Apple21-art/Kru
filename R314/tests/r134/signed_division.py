#!/usr/bin/env python3
"""Check emitted signed i32 constant quotients/remainders against exact integers.
Host Python is an oracle only. Calls native freestanding functions at full width.
"""
import argparse,ctypes as C,json,mmap,random,struct,subprocess,tempfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
def trunc(x,d):return (abs(x)//abs(d))*(-1 if (x<0)!=(d<0) else 1)
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--root',type=Path,default=ROOT);ap.add_argument('--quick',action='store_true');ap.add_argument('--allow-idiv',action='store_true');ap.add_argument('--output',type=Path);a=ap.parse_args()
 rng=random.Random(0x134D1);divisors=[3,-3,5,-5,7,-7,10,-10,31,-31,127,-127,257,-257,65537,-65537,2147483647,-2147483647,1073741825,-1073741825]
 if not a.quick:divisors+=list(range(3,260))+[-x for x in range(3,260)]+[rng.randrange(3,1<<31)*rng.choice((-1,1)) for _ in range(64)]
 divisors=sorted(set(d for d in divisors if abs(d)&(abs(d)-1)))
 checks=programs=0;failures=[]
 with tempfile.TemporaryDirectory(prefix='kru-r134-sdiv-') as td:
  d=Path(td)
  for den in divisors:
   for op in ('/','%'):
    for rounds in (1,2):
     # Loop-carried values force the generic CFG emitter, not a leaf-only recognizer.
     src=d/'case.kru';out=d/'case.elf'
     src.write_text(f'pub fn main(x:i32)->i32{{var y:=x;var i:=0;while i<{rounds}{{y=y{op}{den}i32;i+=1}}ret y}}')
     p=subprocess.run([a.root/'kru','fast-build',src,out],capture_output=True,timeout=8)
     if p.returncode:raise AssertionError((den,op,p.stderr))
     image=out.read_bytes();entry=0x209+struct.unpack_from('<i',image,0x205)[0]
     # Inspect actual code, never a byte substring that could be immediate data.
     dis=subprocess.check_output(['objdump','-D','-b','binary','-m','i386:x86-64',f'--start-address={entry}',out],text=True)
     if not a.allow_idiv and any('\tidiv' in line for line in dis.splitlines()):
      failures.append({'divisor':den,'op':op,'failure':'constant division still emits IDIV'})
      continue
     mem=mmap.mmap(-1,len(image),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC);mem.write(image)
     fn=C.CFUNCTYPE(C.c_uint32,C.c_int32)(C.addressof(C.c_char.from_buffer(mem))+entry)
     seeds=[-(1<<31),-(1<<31)+1,-(1<<31)+2,(1<<31)-1,(1<<31)-2,0,1,-1,den,-den]
     seeds+=[x for k in (-3,-2,-1,0,1,2,3) for x in (k*abs(den)-1,k*abs(den),k*abs(den)+1) if -(1<<31)<=x<1<<31]
     seeds+=list(range(-128,128)) if a.quick else list(range(-512,512))
     seeds+=[rng.randrange(-(1<<31),1<<31) for _ in range(32 if a.quick else 256)]
     # Exhaust every signed 16-bit dividend for a selected denominator set.
     if not a.quick and abs(den) in (3,7,10,127,257,65537):seeds+=range(-32768,32768)
     for x in seeds:
      want=x
      for _ in range(rounds):
       q=trunc(want,den);want=q if op=='/' else want-q*den
      got=fn(x);checks+=1
      if got!=want&0xffffffff:
       failures.append({'divisor':den,'op':op,'x':x,'expected':want&0xffffffff,'actual':got});break
     del fn;mem.close();programs+=1
 result={'programs':programs,'full_width_checks':checks,'divisors':len(divisors),'seed':0x134D1,'failures':failures,'scope':'generic CFG emitter; nonpower signed i32 constants; one and two loop iterations observed independently'}
 if a.output:a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n')
 print(json.dumps(result,indent=2))
 if failures:raise SystemExit(1)
if __name__=='__main__':main()
