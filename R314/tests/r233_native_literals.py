#!/usr/bin/env python3
"""R233 native SIMD support for inline byte constants, including traps and tails."""
from pathlib import Path
import subprocess, tempfile
ROOT=Path(__file__).resolve().parents[1]
BIN=ROOT/'kru-wide180'

def build(src, outfile, *flags):
    source=outfile.with_suffix('.kru')
    source.write_text(src)
    p=subprocess.run([str(BIN),str(source),str(outfile),'--ssa-cfg','--baseline',*flags],
                     timeout=20,capture_output=True)
    assert p.returncode==0,(source,p.stderr.decode())
    return outfile,source

def asm(file):
    return subprocess.check_output(['objdump','-D','-b','binary','-m','i386:x86-64',
                                    '--start-address=256',str(file)],text=True)

def execute(file,data):
    p=subprocess.run([str(file)],input=data,capture_output=True,timeout=8)
    return p.returncode,p.stdout,p.stderr


def main():
    checks=0
    with tempfile.TemporaryDirectory(prefix='kru-r233-lit-') as td:
        t=Path(td)
        for value in (-1,0,1,13,127,254,255,256,257,512,2147483647):
            source=('fn main()->i32 {let a:buffer=buf(161);let n:i32=getc();'
                    f'for i in 0..n {{a[i]={value};}}'
                    'var s:i32=0;for j in 0..n {s+=a[j];}ret s;}')
            stem=f'lit-{str(value).replace("-","neg")}'
            opt,src=build(source,t/(stem+'-opt.elf'))
            ref,_=build(source,t/(stem+'-ref.elf'),'--scalar-loops')
            code=asm(opt)
            expected_vector=(0<=value<=255)
            assert ('punpcklbw' in code)==expected_vector,(value,'unexpected vector policy')
            assert 'punpcklbw' not in asm(ref)
            for n in (0,1,15,31,32,33,63,64,95,127,160,161,162,255):
                got=execute(opt,bytes((n,)))
                want=execute(ref,bytes((n,)))
                assert got==want,(stem,n,got,want)
                checks+=1
        # Repeated inline literals are independently selected, and a later
        # consumer sees the most recent stored constant, including tail bytes.
        source='''fn main()->i32 {
            let b:buffer=buf(161);let n:i32=getc();
            for i in 0..n {b[i]=13;}
            for j in 0..n {b[j]=255;}
            for k in 0..n {b[k]=0;}
            var z:i32=7;for q in 0..n {z+=b[q];}ret z;
        }'''
        opt,src=build(source,t/'sequence-opt.elf')
        ref,_=build(source,t/'sequence-ref.elf','--scalar-loops')
        assert asm(opt).count('punpcklbw')==3
        for n in (0,1,31,32,33,64,160,161,162,255):
            assert execute(opt,bytes((n,)))==execute(ref,bytes((n,)))
            checks+=1
        # Public driver and typed Machine replay must emit exactly the
        # optimized ELF, not a separate semantics or unpinned backend.
        public=t/'sequence-public.elf';machine=t/'sequence.krmach';replay=t/'sequence-replay.elf'
        subprocess.run([str(ROOT/'kru'),'wide-build',str(src),str(public),'--baseline'],
                       check=True,timeout=20)
        subprocess.run([str(ROOT/'kru'),'emit-ssa-machine',str(src),str(machine)],
                       check=True,timeout=20)
        subprocess.run([str(ROOT/'kru'),'wide-build',str(machine),str(replay),'--baseline'],
                       check=True,timeout=20)
        assert public.read_bytes()==opt.read_bytes()==replay.read_bytes()
        print(f'R233 literal SIMD: {checks} optimized-vs-scalar executions, '
              'i32, invalid-byte traps, short/tail/full spans, consecutive fills, '
              'public driver and typed Machine replay PASS')

if __name__=='__main__': main()
