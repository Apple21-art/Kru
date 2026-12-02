#!/usr/bin/env python3
"""Deterministic multi-loop optimizer differential oracle (not production Kru)."""
import os
from pathlib import Path
import random
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parents[2]
WIDE=Path(os.environ.get('KRU_R231_BIN', ROOT/'kru-wide180')).resolve()
seed=0x231C0DE
rnd=random.Random(seed)

operations=(
    'a[i]=v;',
    'b[i]=a[i];',
    'sum+=a[i];',
    'sum+=b[i];',
    'sum=(sum*3+i)^v;',
    'a[i]=b[i];',
)

def execute(program,data):
    p=subprocess.run([program],input=data,capture_output=True,timeout=4)
    return p.returncode,p.stdout,p.stderr


def main():
    paired=0
    programs=0
    with tempfile.TemporaryDirectory(prefix='kru-r231-diff-') as tmp:
        directory=Path(tmp)
        for case in range(72):
            # Keep a dedicated variable for each loop induction and preserve
            # source-side ordered effects including partial writes and traps.
            kinds=[rnd.randrange(len(operations)) for _ in range(1+(case%9))]
            if case%3==0:
                kinds[0]=0
            if case%4==0:
                kinds[-1]=2
            program=('fn main()->i32 {let a:buffer=buf(161); '
                     'let b:buffer=buf(161); let n:i32=getc(); '
                     'let start:i32=getc()-1; let v:i32=getc(); '
                     'var sum:i32=0;\n'
                     + '\n'.join('for i in start..n {' + operations[k] + '}'
                                 for k in kinds)
                     + '\nret sum; }\n')
            src=directory/f'{case}.kru'
            opt=directory/f'{case}-opt.elf'
            plain=directory/f'{case}-plain.elf'
            src.write_text(program)
            for path,flags in ((opt,()),(plain,('--scalar-loops',))):
                p=subprocess.run([WIDE,src,path,'--ssa-cfg',*flags],
                                 capture_output=True,timeout=15)
                assert p.returncode==0, (case,kinds,path,p.returncode,p.stderr)
            programs+=1
            for n in (0,1,15,31,32,33,63,127,161,162,200,255):
                start=rnd.choice((0,1,2,15,31,32,33,160,161,162,255))
                value=rnd.choice((0,1,7,64,127,255))
                data=bytes((n,start,value))
                expected=execute(plain,data)
                actual=execute(opt,data)
                assert actual==expected, (case,kinds,n,start,value,actual,expected)
                paired+=1
    print(f'R231 deterministic multi-loop differential: {programs} programs, '
          f'{paired} paired executions, seed {seed:#x}, PASS')

if __name__=='__main__':main()
