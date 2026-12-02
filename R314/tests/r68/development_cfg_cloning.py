#!/usr/bin/env python3
"""R67/R68 native x86-64 end-to-end differential oracle.
Uses a pinned R67 freestanding compiler and the maintained R68 stage. Python
only generates/checks cases in the developer suite, never production builds.
"""
from pathlib import Path
import random
import struct
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parents[2]
OLD=ROOT/'tests/r68/fixtures/r67-ssa37.elf'
NEW=ROOT/'build/bootstrap/kru-ssa37.elf'
BACKEND=ROOT/'build/bootstrap/kru-machine37.elf'
RNG=random.Random(0x68168)

def invoke(cmd, input=None, timeout=15):
    p=subprocess.run([str(c) for c in cmd], input=input, capture_output=True, timeout=timeout)
    if p.returncode:
        raise AssertionError(f'{cmd} failed: code={p.returncode}, stderr={p.stderr[:240]!r}')
    return p.stdout

def count_calls(ssa):
    assert ssa[:8]==b'KRSSA059'
    sz=struct.unpack_from('<I',ssa,8)[0]
    hir=ssa[32:32+sz]
    nfunc,nrec=struct.unpack_from('<II',hir,8)
    off=16+nfunc*8
    return sum(hir[off+8*i]==5 for i in range(nrec))

cases=0; removed=0; preserved=0
with tempfile.TemporaryDirectory(prefix='kru-r68-differential-') as directory:
    wd=Path(directory)
    for typ in ('i32','u32','i64','u64'):
        for variant in ('multi','branch','loop','manycalls'):
            for k in range(9):
                a=RNG.randint(1,300)
                b=RNG.randint(1,150)
                if typ.startswith('i') and k%2:
                    a=-a
                if typ.startswith('i') and k%3==1:
                    b=-b
                def literal(x):
                    return f'{x}{typ}' if x>=0 else f'(0{typ}-{abs(x)}{typ})'
                if variant=='multi':
                    body=f'let v:=a+b; let w:=v*3{typ}; ret w-b'
                    expected=(a+b)*3-b
                    call=f'inner({literal(a)},{literal(b)})'
                    tests=f'assert_equal({call},{literal(expected)})'
                elif variant=='branch':
                    body=f'let s:=a+b; if s>20{typ} {{ let t:=s*2{typ}; ret t-b }} let q:=s+b; ret q'
                    expected=(a+b)*2-b if a+b>20 else a+2*b
                    tests=f'assert_equal(inner({literal(a)},{literal(b)}),{literal(expected)})'
                elif variant=='loop':
                    body=f'var acc:=a; var i:=0{typ}; while i<3{typ} {{ acc+=b; i+=1{typ} }} ret acc*2{typ}'
                    expected=(a+3*b)*2
                    tests=f'assert_equal(inner({literal(a)},{literal(b)}),{literal(expected)})'
                else:
                    body=f'let v:=a+b; let w:=v*3{typ}; ret w-b'
                    tests='; '.join(f'assert_equal(inner({literal(a+j)},{literal(b)}),{literal((a+j+b)*3-b)})' for j in range(6))
                source=(f'fn inner(a:{typ},b:{typ})->{typ} {{ {body} }}\n'
                        f'pub fn main()->i32 {{ {tests}; ret 0 }}\n')
                (wd/'test.kru').write_text(source)
                try:
                    invoke([ROOT/'kru','typed-hir',wd/'test.kru',wd/'test.hir'])
                    hir=(wd/'test.hir').read_bytes()
                    ssas=[]
                    for label,compiler in (('R67',OLD),('R68',NEW)):
                        ssa=invoke([compiler],hir)
                        mach=invoke([compiler],ssa)
                        elf=invoke([BACKEND],mach)
                        binary=wd/f'{label}.elf'; binary.write_bytes(elf);binary.chmod(0o755)
                        invoke([binary])
                        ssas.append(ssa)
                    before,after=map(count_calls,ssas)
                    if after<before:removed+=before-after
                    else:preserved+=1
                    cases+=1
                except Exception:
                    print('CASE:',source,flush=True)
                    raise
            print('PASS',typ,variant,'9 programs',flush=True)
print(f'R68 CFG differential PASS: {cases} programs, {cases*2} full-width executable validations, {removed} calls newly eliminated, {preserved} no-additional-elimination programs')
