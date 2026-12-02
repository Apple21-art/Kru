#!/usr/bin/env python3
"""R237 independent two-load SIMD, proof witness, alias and scalar parity.

Test harness only: emitted compiler remains native x86-64 assembly.
"""
import itertools, os, random, re, subprocess, tempfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
COMPILER=Path(os.environ.get('KRU_R237_BIN',ROOT/'kru-wide180'))
OPS={'^':'pxor','&':'pand','|':'por'}

def source(op,reverse=False):
    exp=f's2[i]{op}s1[i]' if reverse else f's1[i]{op}s2[i]'
    return f'''fn transform(dst:buffer,s1:buffer,s2:buffer,n:i32,start:i32)->i32 {{
 for i in start..n {{ dst[i]={exp}; }}
 ret n;
}}
fn main()->i32 {{
 let data:buffer=buf(180);let other:buffer=buf(180);let third:buffer=buf(180);
 let rd:i32=readbuf(data,180);
 let init1:i32=fillbuf(other,117,180);let init2:i32=fillbuf(third,47,180);
 let n:i32=getc();let start:i32=getc()-1;let mode:i32=getc();
 var s1:buffer=subbuf(data,1,129);var s2:buffer=subbuf(other,6,129);
 var dst:buffer=subbuf(third,3,129);
 if mode==1 {{dst=subbuf(data,5,129);}}
 if mode==2 {{s1=subbuf(data,5,129);dst=subbuf(data,1,129);}}
 if mode==3 {{dst=subbuf(other,8,129);}}
 if mode==4 {{s2=subbuf(other,8,129);dst=subbuf(other,2,129);}}
 if mode==5 {{s2=s1;}}
 if mode==6 {{dst=s2;}}
 if mode==7 {{dst=s1;}}
 let done:i32=transform(dst,s1,s2,n,start);
 let output:i32=writebuf(dst,129);
 ret done;
}}'''

def compile(src,out,*flags):
 p=subprocess.run([str(COMPILER),str(src),str(out),'--ssa-cfg',*flags],capture_output=True,timeout=25)
 assert p.returncode==0,(src,flags,p.stderr.decode(errors='replace'))

def disas(exe):
 return subprocess.check_output(['objdump','-D','-b','binary','-m','i386:x86-64','-M','intel','--start-address=256',str(exe)],text=True,timeout=10)

def run(exe,inp):
 p=subprocess.run([str(exe)],input=inp,capture_output=True,timeout=4)
 return (p.returncode,p.stdout,p.stderr)

def witness(exe,op):
 asm=disas(exe)
 assert re.search(r'\b'+OPS[op]+r'\s+xmm0,xmm2\b',asm),('missing two-load SIMD',op)
 assert len(re.findall(r'\bmovdqu\b',asm))>=6,('missing two-source SIMD memory accesses',op)

def main():
 rng=random.Random(237202)
 checked=0
 with tempfile.TemporaryDirectory(prefix='kru-r237-dual-') as td:
  d=Path(td)
  for op,rev in itertools.product(OPS,(False,True)):
   key=OPS[op]+str(int(rev));src=d/(key+'.kru');exe=d/(key+'-opt');ref=d/(key+'-scalar')
   src.write_text(source(op,rev))
   compile(src,exe,'--baseline');compile(src,ref,'--scalar-loops')
   witness(exe,op)
   assert not re.search(r'\b'+OPS[op]+r'\s+xmm0,xmm2\b',disas(ref))
   for n,start,mode in itertools.product((0,1,15,31,32,33,63,64,127,129,130),(-1,0,1,31,129),range(8)):
    inp=bytes(rng.randrange(256) for _ in range(180))+bytes((n,start+1,mode))
    a,b=run(exe,inp),run(ref,inp)
    assert a==b,(op,rev,n,start,mode,a,b)
    checked+=1
  # Three independent maps in one function use separate byte op metadata.
  src=d/'many.kru';exe=d/'many-opt';ref=d/'many-ref'
  src.write_text('''fn main()->i32 {
 let a:buffer=buf(200);let b:buffer=buf(200);let c:buffer=buf(200);
 let ka:i32=fillbuf(a,11,200);let kb:i32=fillbuf(b,51,200);
 let n:i32=getc();
 for i in 0..n {c[i]=a[i]^b[i];}
 for j in 0..n {b[j]=a[j]&c[j];}
 for k in 0..n {a[k]=b[k]|c[k];}
 ret a[75]+b[76]+c[77];
}''')
  compile(src,exe,'--baseline');compile(src,ref,'--scalar-loops')
  asm=disas(exe)
  for sym in OPS:
   assert re.search(r'\b'+OPS[sym]+r'\s+xmm0,xmm2\b',asm),('3-loop',sym)
  for n in (0,1,31,32,33,95,129,199,200,201,255):
   assert run(exe,bytes((n,)))==run(ref,bytes((n,))),'3loop '+str(n)
   checked+=1
  # i64-indexed get64/set64 dual reads retain the same proof.
  src=d/'wide64.kru';exe=d/'wide64-opt';ref=d/'wide64-ref'
  src.write_text('''fn map(d:buffer,a:buffer,b:buffer,n:i64,start:i64)->i32 {
 for i in start..n {let saved:i32=set64(d,i,get64(a,i)^get64(b,i));}
 ret 17;
}
fn main()->i32 {
 let a:buffer=buf64(129);let b:buffer=buf64(129);let d:buffer=buf64(129);
 let x:i64=fillbuf64(a,85,129);let y:i64=fillbuf64(b,29,129);
 let n:i64=129;
 let z:i32=map(d,a,b,n,0);
 ret get64(d,63);
}''')
  compile(src,exe,'--baseline');compile(src,ref,'--scalar-loops')
  witness(exe,'^')
  assert run(exe,b'')==run(ref,b'')
  checked+=1
  disabled=d/'off';compile(src,disabled,'--no-vector')
  assert not re.search(r'\bpxor\s+xmm0,xmm2\b',disas(disabled))
 print('R237 two-load AND/XOR/OR SSE2:',checked,'optimized/scalar executions passed')
if __name__=='__main__':main()
