#!/usr/bin/env python3
"""Two-node byte-map SIMD: verify actual opcodes, aliases and scalar fault order.

Test-only Python; compilation and generated code remain native assembly/ELF.
"""
import itertools
import os
from pathlib import Path
import random
import re
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
WIDE = Path(os.environ.get('KRU_R236_BIN', ROOT / 'kru-wide180')).resolve()
MNEMONIC = {'&':'pand','^':'pxor','|':'por'}


def source(op1,op2,m1='getc()',m2='getc()',reverse=False):
    left=f'(src[i]{op1}a)'
    value=f'b{op2}{left}' if reverse else f'{left}{op2}b'
    return f'''fn transform(dst:buffer,src:buffer,n:i32,start:i32,a:i32,b:i32)->i32 {{
 for i in start..n {{dst[i]={value};}}
 ret n;
}}
fn main()->i32 {{
 let data:buffer=buf(180); let other:buffer=buf(180);
 let read:i32=readbuf(data,180);
 let n:i32=getc(); let start:i32=getc()-1;
 let a:i32={m1}; let b:i32={m2}; let mode:i32=getc();
 var src:buffer=subbuf(data,1,129);
 var dst:buffer=subbuf(other,3,129);
 if mode==1 {{dst=subbuf(data,5,129);}}
 if mode==2 {{src=subbuf(data,5,129);dst=subbuf(data,1,129);}}
 if mode==3 {{dst=src;}}
 let done:i32=transform(dst,src,n,start,a,b);
 let out:i32=writebuf(dst,129);
 ret done;
}}
'''


def compile_(src, output, *opts):
    p=subprocess.run([str(WIDE),str(src),str(output),'--ssa-cfg',*opts],
                     capture_output=True, timeout=25)
    assert p.returncode==0,(src,opts,p.stderr,p.stdout)


def dump(binary):
    return subprocess.check_output(['objdump','-D','-b','binary', '-m','i386:x86-64',
                                   '-M','intel','--start-address=256',str(binary)],
                                   text=True,timeout=10)


def run(binary, data):
    p=subprocess.run([str(binary)], input=data, capture_output=True,timeout=3)
    return (p.returncode,p.stdout,p.stderr)


def witness(binary, op1,op2):
    asm=dump(binary)
    assert re.search(r'\b'+MNEMONIC[op1]+r'\s+xmm0,xmm7\b',asm), (op1,op2,'first op')
    assert re.search(r'\b'+MNEMONIC[op2]+r'\s+xmm0,xmm6\b',asm), (op1,op2,'second op')
    assert len(re.findall(r'\bmovdqu\b',asm))>=4, (op1,op2,'loads/stores')


def main():
    rng=random.Random(23611)
    checked=0
    with tempfile.TemporaryDirectory(prefix='kru-r236-chain-') as td:
        t=Path(td)
        for op1,op2 in itertools.product(MNEMONIC,MNEMONIC):
            stem=MNEMONIC[op1]+'_'+MNEMONIC[op2]
            src=t/(stem+'.kru');opt=t/(stem+'-simd.elf');ref=t/(stem+'-scalar.elf')
            src.write_text(source(op1,op2))
            compile_(src,opt,'--baseline');compile_(src,ref,'--scalar-loops')
            witness(opt,op1,op2)
            assert not re.search(r'\b'+MNEMONIC[op2]+r'\s+xmm0,xmm6\b',dump(ref))
            for n in (0,1,31,32,33,95,129,130):
                for start in (-1,0,1,17,129):
                    for a,b in ((0,0),(1,2),(17,85),(127,255),(255,255)):
                        for mode in (0,1,2,3):
                            inp=bytes(rng.randrange(256) for _ in range(180))+bytes((n,start+1,a,b,mode))
                            got,base=run(opt,inp),run(ref,inp)
                            assert got==base,(stem,n,start,a,b,mode,got,base)
                            checked+=1
        # Reverse second-ALU operand order and dynamic mask validity.
        for idx,(a_expr,b_expr,reverse) in enumerate((
          ('getc()+1','getc()',False),('getc()','getc()-1',False),('getc()','getc()',True))):
            src=t/f'extra{idx}.kru';opt=t/f'extra{idx}-opt.elf';ref=t/f'extra{idx}-ref.elf'
            src.write_text(source('^','&',a_expr,b_expr,reverse))
            compile_(src,opt,'--baseline');compile_(src,ref,'--scalar-loops')
            witness(opt,'^','&')
            for n in (0,31,32,33,64,129,130):
                for a,b in ((0,0),(255,255),(17,85),(255,0)):
                    for mode in (0,1,2,3):
                        inp=bytes(range(180))+bytes((n,1,a,b,mode))
                        assert run(opt,inp)==run(ref,inp),(idx,n,a,b,mode)
                        checked+=1
        # i64 counted iteration with get64/set64 must emit the same SSE2 DAG.
        src=t/'wide64.kru';opt=t/'wide64-opt.elf';ref=t/'wide64-ref.elf'
        src.write_text('''fn map(dst:buffer,src:buffer,n:i64,start:i64,a:i32,b:i32)->i32 {
 for i in start..n {let saved:i32=set64(dst,i,(get64(src,i)^a)&b);}
 ret 3;
}
fn main()->i32 {let src:buffer=buf64(129);let dst:buffer=buf64(129);
 let filled:i64=fillbuf64(src,101,129);
 let a:i32=getc();let b:i32=getc();
 let done:i32=map(dst,src,129,0,a,b);
 ret get64(dst,63);
}''')
        compile_(src,opt,'--baseline');compile_(src,ref,'--scalar-loops')
        witness(opt,'^','&')
        for a in (0,1,127,255):
            for b in (0,17,255):
                assert run(opt,bytes((a,b)))==run(ref,bytes((a,b))), ('i64',a,b)
                checked+=1
        # More than one two-node loop in a single function must have distinct
        # proof-table masks and opcodes. Include an unrelated arithmetic loop.
        src=t/'mixed.kru';opt=t/'mixed-opt.elf';ref=t/'mixed-ref.elf'
        src.write_text('''fn main()->i32 {
 let s:buffer=buf(145);let d:buffer=buf(145);
 let ok:i32=fillbuf(s,91,145);
 let a:i32=getc();let b:i32=getc();let n:i32=getc();
 for i in 0..n {d[i]=(s[i]^a)&b;}
 var z:i32=7;for j in 0..n {z=z*3+j;}
 for k in 0..n {s[k]=(d[k]|b)^a;}
 ret s[35]+z;
}''')
        compile_(src,opt,'--baseline');compile_(src,ref,'--scalar-loops')
        asm=dump(opt)
        for mnemonic in ('pand','pxor','por'):
            assert mnemonic in asm, ('mixed, missing', mnemonic)
        for a in (0,1,17,127,255):
            for b in (0,7,131,255):
                for n in (0,31,32,33,63,127,145,146,255):
                    inp=bytes((a,b,n))
                    assert run(opt,inp)==run(ref,inp), ('mixed',a,b,n)
                    checked+=1
    print('R236 two-node native AND/XOR/OR byte-DAG:',checked,'optimized/scalar executions passed')

if __name__=='__main__':main()
