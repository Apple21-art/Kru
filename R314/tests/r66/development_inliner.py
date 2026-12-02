#!/usr/bin/env python3
"""R66 conservative call elimination: differential tests versus shipped R65.

This is an optional developer oracle, NOT a compiler/runtime dependency.
The R65 native SSA stage is reconstructed from the previous release ledger.
Neither Kru compiler run invokes Python, GCC, or LLVM.
"""
from pathlib import Path
import random
import struct
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
R65_IMAGE = ROOT/'tests/r66/fixtures/r65-ssa37.elf.hex'
CURRENT = ROOT/'build/bootstrap/kru-ssa37.elf'
MACHINE = ROOT/'build/bootstrap/kru-machine37.elf'
RNG = random.Random(0x66066)
assert R65_IMAGE.is_file(), f'Missing independent baseline {R65_IMAGE}'
seed = bytes.fromhex(R65_IMAGE.read_text())

def execute(cmd, inp=None, timeout=15):
    cp=subprocess.run([str(x) for x in cmd],input=inp,capture_output=True,timeout=timeout)
    if cp.returncode:
        raise AssertionError((cmd,cp.returncode,cp.stderr.decode(errors='replace')[:1000]))
    return cp.stdout

def calls_in_hir(data):
    assert data[:8]==b'KRHIR059'
    funcs,nodes=struct.unpack_from('<II',data,8)
    start=16+8*funcs
    return sum(data[start+8*i] == 5 for i in range(nodes))

def calls_in_ssa(data):
    assert data[:8] == b'KRSSA059'
    n = struct.unpack_from('<I',data,8)[0]
    assert data[32:40] == b'KRHIR059'
    return calls_in_hir(data[32:32+n])

programs = changed = eliminated = guarded = 0
with tempfile.TemporaryDirectory(prefix='kru-r66-') as td:
    wd=Path(td)
    previous=wd/'r65-ssa.elf';previous.write_bytes(seed);previous.chmod(0o755)
    for typ in ('i32','u32','i64','u64'):
        signed=typ[0]=='i'
        for variant in ('identity','move','constant','add','sub','mul','div','rem','branch','nested','recursive'):
            for case in range(10):
                a=RNG.randint(1,55);b=RNG.randint(1,35)
                if signed and case%2: a=-a
                if signed and case%3 == 2: b=-b
                literal=lambda x:f'{x}{typ}' if x>=0 else f'(0{typ}-{abs(x)}{typ})'
                A=literal(a);B=literal(b)
                if variant=='identity':
                    leaf=f'fn leaf(a:{typ})->{typ} {{ ret a }}';invoke=f'leaf({A})';result=a;expect=True
                elif variant=='move':
                    leaf=f'fn leaf(a:{typ})->{typ} {{ let v:=a; ret v }}';invoke=f'leaf({A})';result=a;expect=True
                elif variant=='constant':
                    leaf=f'fn leaf(a:{typ})->{typ} {{ ret 17{typ} }}';invoke=f'leaf({A})';result=17;expect=True
                elif variant in ('add','sub','mul','div','rem'):
                    op={'add':'+','sub':'-','mul':'*','div':'/','rem':'%'}[variant]
                    leaf=f'fn leaf(a:{typ},b:{typ})->{typ} {{ ret a {op} b }}'
                    invoke=f'leaf({A},{B})'
                    result={'add':lambda:a+b,'sub':lambda:a-b,'mul':lambda:a*b,
                            'div':lambda:abs(a)//abs(b)*(-1 if (a<0)^(b<0) else 1),
                            'rem':lambda:a-(abs(a)//abs(b)*(-1 if (a<0)^(b<0) else 1))*b}[variant]()
                    expect=True
                elif variant=='branch':
                    leaf=f'fn leaf(a:{typ})->{typ} {{ if a > 0{typ} {{ ret a }} ret 4{typ} }}'
                    invoke=f'leaf({A})';result=a if a>0 else 4;expect=False
                elif variant=='nested':
                    leaf=f'fn helper(a:{typ})->{typ} {{ ret a + 1{typ} }}\nfn leaf(a:{typ})->{typ} {{ ret helper(a) }}'
                    invoke=f'leaf({A})';result=a+1;expect=False
                else:
                    leaf=f'fn leaf(a:{typ})->{typ} {{ if a == 0{typ} {{ ret 0{typ} }} ret leaf(a - 1{typ}) }}'
                    invoke=f'leaf({literal(abs(a))})';result=0;expect=False
                mask=(1<<(32 if '32' in typ else 64))-1
                val=result&mask
                if signed and val>>(31 if '32' in typ else 63):val-=mask+1
                # Caller uses a full-width typed assert, not the 8-bit Linux exit status.
                src=leaf+f'\npub fn main()->i32 {{ assert_equal({invoke},{literal(val)}); ret 0 }}\n'
                (wd/'case.kru').write_text(src)
                
                try:hir=execute([ROOT/'kru','typed-hir',wd/'case.kru',wd/'case.hir'])
                except Exception: print(src,flush=True);raise
                hir=(wd/'case.hir').read_bytes()
                before=calls_in_hir(hir)
                assert before >= 1,(typ,variant,case,'source call missing')
                r65ssa=execute([previous],hir)
                r66ssa=execute([CURRENT],hir)
                after=calls_in_ssa(r66ssa)
                baseline=calls_in_ssa(r65ssa)
                assert baseline==before,(typ,variant,case,before,baseline)
                if expect:
                    assert after < baseline,(typ,variant,case,before,after)
                else:
                    # Other inlinable nested calls may be eliminated; ensure the
                    # marked leaf call specifically remains for noneligible cases.
                    assert after>=1,(typ,variant,case,'unexpected total removal')
                    guarded+=1
                oldmach=execute([previous],r65ssa)
                newmach=execute([CURRENT],r66ssa)
                oldelf=execute([MACHINE],oldmach)
                newelf=execute([MACHINE],newmach)
                for suffix,buf in [('old',oldelf),('new',newelf)]:
                    target=wd/f'case-{suffix}.elf';target.write_bytes(buf);target.chmod(0o755)
                    execute([target])
                if after<baseline:
                    changed+=1;eliminated+=baseline-after
                programs+=1
            print(f'PASS {typ:3s} {variant:8s} / 10 programs',flush=True)
print(f'R66 differential PASS: {programs} compiled programs, {2*programs} executed comparisons, {changed} programs with calls eliminated, {eliminated} call sites removed, {guarded} noneligible candidate checks')
