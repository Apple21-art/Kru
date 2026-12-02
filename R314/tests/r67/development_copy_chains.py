#!/usr/bin/env python3
"""Optional R66-vs-R67 full-width native differential inlining oracle.

Two independent native SSA executables (R66 frozen and current R67) lower the
same typed frontend HIR; the unchanged first-party Machine IR stage emits both
ELF programs. Python is a test driver, never a Kru compilation dependency.
"""
from pathlib import Path
import random
import struct
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
BASE = bytes.fromhex((ROOT/'tests/r67/fixtures/r66-ssa37.elf.hex').read_text())
CURRENT = ROOT/'tests/r67/fixtures/r67-ssa37.elf'
MACHINE = ROOT/'build/bootstrap/kru-machine37.elf'
RNG = random.Random(0x67067)

def invoke(command, data=None, timeout=15):
    p = subprocess.run([str(x) for x in command], input=data,
                       capture_output=True, timeout=timeout)
    if p.returncode:
        raise AssertionError(f'{command}: rc={p.returncode}: {p.stderr[:300]!r}')
    return p.stdout

def call_count(hir):
    assert hir[:8] == b'KRHIR059'
    nf,nn=struct.unpack_from('<II',hir,8)
    st=16+nf*8
    return sum(hir[st+8*k]==5 for k in range(nn))

def ssa_calls(blob):
    assert blob[:8]==b'KRSSA059'
    sz=struct.unpack_from('<I',blob,8)[0]
    return call_count(blob[32:32+sz])

cases=0
optimized=0
preserved=0
with tempfile.TemporaryDirectory(prefix='kru-r67-diff-') as tmp:
    wd=Path(tmp)
    old=wd/'r66.elf'
    old.write_bytes(BASE)
    old.chmod(0o755)
    for typ in ('i32','u32','i64','u64'):
        bits=32 if '32' in typ else 64
        signed=typ.startswith('i')
        for variant in ('alias','add','sub','mul','div','rem','branch','unused'):
            for k in range(7):
                a=RNG.randrange(1,1000)
                b=RNG.randrange(1,100)
                if signed and k%2:a=-a
                if signed and k%3==2:b=-b
                fmt=lambda value:(f'{value}{typ}' if value>=0 else f'(0{typ}-{abs(value)}{typ})')
                if variant=='alias':
                    body='let x:=a; let y:=x; let z:=y; ret z'
                    ret=a
                elif variant=='branch':
                    body=f'if a > 0{typ} {{ ret a+b }} ret a'
                    ret=a+b if a>0 else a
                elif variant=='unused':
                    body='let ignored:=a/b; ret a'
                    ret=a
                else:
                    op={'add':'+','sub':'-','mul':'*','div':'/','rem':'%'}[variant]
                    body=f'let x:=a; let y:=x; let z:=b; let t:=y {op} z; let q:=t; ret q'
                    if variant=='add':ret=a+b
                    elif variant=='sub':ret=a-b
                    elif variant=='mul':ret=a*b
                    else:
                        q=(abs(a)//abs(b))*(-1 if (a<0) ^ (b<0) else 1)
                        ret=q if variant=='div' else a-q*b
                mask=(1<<bits)-1
                ret &=mask
                if signed and ret >> (bits-1):ret -=1<<bits
                src=(f'fn leaf(a:{typ},b:{typ})->{typ} {{ {body} }}\n'
                     f'pub fn main()->i32 {{ assert_equal(leaf({fmt(a)},{fmt(b)}),{fmt(ret)}); ret 0 }}\n')
                (wd/'case.kru').write_text(src)
                try:
                    invoke([ROOT/'kru','typed-hir',wd/'case.kru',wd/'case.hir'])
                    hir=(wd/'case.hir').read_bytes()
                    prev=invoke([old],hir)
                    curr=invoke([CURRENT],hir)
                    pc,cc=ssa_calls(prev),ssa_calls(curr)
                    if variant in ('branch','unused'):
                        assert cc==pc,(typ,variant,k,pc,cc)
                        preserved+=1
                    else:
                        assert cc<pc,(typ,variant,k,pc,cc)
                        optimized+=1
                    for stage,ssa in (('R66',prev),('R67',curr)):
                        machine=invoke([old if stage=='R66' else CURRENT],ssa)
                        elf=invoke([MACHINE],machine)
                        exe=wd/f'{stage}.elf';exe.write_bytes(elf);exe.chmod(0o755)
                        invoke([exe])
                    cases+=1
                except Exception:
                    print('FAILED SOURCE:',src,flush=True)
                    raise
            print(f'PASS {typ} {variant}: 7 paired programs',flush=True)
print(f'R67 differential PASS: {cases} programs, {2*cases} native executions, {optimized} newly optimized, {preserved} deliberately retained call cases')
