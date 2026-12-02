#!/usr/bin/env python3
"""R237 three-node native bitwise byte-map vectorization / scalar parity.

Tests executable *instructions* as well as behavior. The production compiler
remains handwritten assembly; Python is used only by this offline test suite.
"""
from __future__ import annotations
from pathlib import Path
from itertools import product
import os,random,re,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[1]
COMPILER=Path(os.environ.get('KRU_R237_BIN',ROOT/'kru-wide180'))
OP={'&':'pand','^':'pxor','|':'por'}

def source(ops, reverse=(False,False,False), masks=('a','b','c')):
    expr='src[i]'
    for sym,rev,mask in zip(ops,reverse,masks):
        expr=f'({mask}{sym}{expr})' if rev else f'({expr}{sym}{mask})'
    return f'''fn map(dst:buffer,src:buffer,n:i32,start:i32,a:i32,b:i32,c:i32)->i32 {{
 for i in start..n {{ dst[i]={expr}; }}
 ret n;
}}
fn main()->i32 {{
 let data:buffer=buf(180); let other:buffer=buf(180);
 let read:i32=readbuf(data,180);
 let n:i32=getc(); let start:i32=getc()-1;
 let a:i32=getc(); let b:i32=getc(); let c:i32=getc();let mode:i32=getc();
 var src:buffer=subbuf(data,1,129);
 var dst:buffer=subbuf(other,3,129);
 if mode==1 {{dst=subbuf(data,5,129);}}
 if mode==2 {{src=subbuf(data,5,129);dst=subbuf(data,1,129);}}
 if mode==3 {{dst=src;}}
 let done:i32=map(dst,src,n,start,a,b,c);
 let out:i32=writebuf(dst,129);
 ret done;
}}'''

def compile(source,exe,flags):
    p=subprocess.run([str(COMPILER),str(source),str(exe),'--ssa-cfg',*flags],capture_output=True,timeout=25)
    assert p.returncode==0,(source,flags,p.stderr.decode(errors='replace'))

def dump(exe):
    return subprocess.check_output(['objdump','-D','-b','binary','-m','i386:x86-64','-M','intel','--start-address=256',str(exe)],text=True,timeout=10)

def run(exe,data):
    p=subprocess.run([str(exe)],input=data,capture_output=True,timeout=3)
    return (p.returncode,p.stdout,p.stderr)

def witness(exe,ops):
    asm=dump(exe)
    for op,reg in zip(ops,('xmm7','xmm6','xmm5')):
        assert re.search(r'\b'+OP[op]+r'\s+xmm0,'+reg+r'\b',asm),(ops,reg,'missing SSE2')
    assert len(re.findall(r'\bmovdqu\b',asm))>=4,ops

def main():
    rng=random.Random(237137)
    checks=0
    with tempfile.TemporaryDirectory(prefix='kru-r237-chain3-') as tmp:
      d=Path(tmp)
      for j,ops in enumerate(product(OP,repeat=3)):
        base=d/f'op{j}';src=base.with_suffix('.kru');exe=Path(str(base)+'-simd');ref=Path(str(base)+'-scalar')
        src.write_text(source(ops))
        compile(src,exe,['--baseline']);compile(src,ref,['--scalar-loops'])
        witness(exe,ops)
        for n,start,masks,mode in product((0,1,31,32,33,64,95,129,130),(-1,0,1,17,129),((0,0,0),(1,2,3),(17,85,227),(255,255,255)),range(4)):
            data=bytes(rng.randrange(256) for _ in range(180))+bytes((n,start+1,*masks,mode))
            a,b=run(exe,data),run(ref,data)
            assert a==b,(ops,n,start,masks,mode,a,b)
            checks+=1
      # Commutative order variants, including duplicates in separate masks.
      for j,rev in enumerate(((True,False,True),(False,True,False),(True,True,True))):
        src=d/f'rev{j}.kru';exe=d/f'rev{j}-simd';ref=d/f'rev{j}-scalar'
        src.write_text(source(('^','&','|'),rev));compile(src,exe,['--baseline']);compile(src,ref,['--scalar-loops'])
        witness(exe,('^','&','|'))
        for n,start,a,b,c,mode in product((0,31,32,33,129,130),(-1,0,1), (0,127,255),(0,127,255),(0,127,255),range(4)):
            data=bytes(range(180))+bytes((n,start+1,a,b,c,mode))
            assert run(exe,data)==run(ref,data),(rev,n,start,a,b,c,mode)
            checks+=1
      # More than one 3-ALU loop, with swapped operator shapes and masks.
      src=d/'mixed.kru'; exe=d/'mixed-opt';ref=d/'mixed-ref'
      src.write_text('''fn main()->i32 {
 let s:buffer=buf(145);let d:buffer=buf(145);
 let k:i32=fillbuf(s,91,145);
 let a:i32=getc();let b:i32=getc();let c:i32=getc();let n:i32=getc();
 for i in 0..n {d[i]=((s[i]^a)&b)|c;}
 for j in 0..n {s[j]=((d[j]|c)^a)&b;}
 ret s[35];
}''')
      compile(src,exe,['--baseline']);compile(src,ref,['--scalar-loops'])
      asm=dump(exe)
      assert len(re.findall(r'\bxmm0,xmm5\b',asm))>=2,'two loops should emit SIMD'
      for a,b,c,n in product((0,17,255),(0,47,255),(0,91,255),(0,31,32,33,95,145,146)):
         inp=bytes((a,b,c,n));assert run(exe,inp)==run(ref,inp),('mixed',a,b,c,n)
         checks+=1
      # Out-of-range negative/high byte masks must fall back to scalar.
      src=d/'invalid.kru';exe=d/'invalid-opt';ref=d/'invalid-ref'
      s=source(('^','&','|')).replace('let c:i32=getc();','let c:i32=getc()-1;')
      src.write_text(s);compile(src,exe,['--baseline']);compile(src,ref,['--scalar-loops']);witness(exe,('^','&','|'))
      for n,mode,c in product((0,31,32,33,129,130),range(4),(0,1,254,255)):
        inp=bytes(range(180))+bytes((n,1,17,85,c,mode))
        assert run(exe,inp)==run(ref,inp),('invalid',n,mode,c)
        checks+=1
      # Verify --no-vector truly emits no three-stage chain.
      off=d/'off';compile(src,off,['--no-vector'])
      assert not re.search(r'\bpor\s+xmm0,xmm5\b',dump(off))
      assert run(off,bytes(range(180))+bytes((129,1,17,85,227,0)))==run(ref,bytes(range(180))+bytes((129,1,17,85,227,0)))
    print(f'R237 3-node SSE2 bitwise chains: {checks} optimized/scalar executions passed')
if __name__=='__main__':main()
