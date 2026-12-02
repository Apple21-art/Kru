#!/usr/bin/env python3
"""Development-only R88 native SSA effect-aware DCE differential oracle.

The compiler under test is the first-party native ELF stage. Python computes
independent expected modular results and drives native x86-64 ELF functions;
no Python/C source backend contributes to the executable being tested.
"""
from __future__ import annotations
import argparse
import importlib.util
import json
import random
import struct
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
R87 = ROOT/'tests/r88/r87-ssa37.elf'
P = argparse.ArgumentParser()
P.add_argument('--reference', type=Path, default=R87)
P.add_argument('--stage', type=Path, default=ROOT/'compiler/prebuilt/kru-ssa37.elf')
P.add_argument('--report', type=Path, default=ROOT/'docs/verification/r88/effects-oracle.json')
A = P.parse_args()
module=importlib.util.spec_from_file_location('r84',ROOT/'tests/r84/arena_oracle.py')
r84=importlib.util.module_from_spec(module);module.loader.exec_module(r84)


def invocation(stage, data, mode=None, fail=False):
    argv=[str(stage)]+([mode] if mode else [])
    p=subprocess.run(argv, input=data, capture_output=True, timeout=20)
    if fail:
        assert p.returncode!=0 and p.stdout==b'', (argv,p.returncode,p.stderr[:100])
    else:
        assert p.returncode==0, (argv,p.returncode,p.stderr[:200])
    return p.stdout


def nrec(ssa):
    assert ssa[:8]==b'KRSSA059'
    return struct.unpack_from('<I',ssa,44)[0]


def opcodes(ssa):
    hir=r84.hir(ssa)
    nf,nn=struct.unpack_from('<II',hir,8)
    start=16+nf*8
    return [hir[start+i*8] for i in range(nn)]


def source(ty, shape):
    c=lambda x: f'{x}{ty}'
    if shape=='chain':
        body=f'let a:{ty}:=x+{c(5)}; let b:{ty}:=a*{c(7)}; let d:{ty}:=b^{c(9)};ret x+{c(3)}'
        expected=lambda cond,x:x+3
    elif shape=='branch':
        body=f'''var y:{ty}:=x
if c>0 {{let dead:{ty}:=x*{c(7)};let unused:{ty}:=dead+{c(9)};y=x+{c(1)}}}
else {{let dead:{ty}:=x^{c(15)};y=x+{c(2)}}}
ret y'''
        expected=lambda cond,x:x+(1 if cond>0 else 2)
    elif shape=='loop':
        body=f'''var sum:{ty}:={c(0)}
var i:i32:=0i32
while i<c {{let dead:{ty}:=x+{c(7)};let unused:{ty}:=dead^{c(8)};sum+=x;i+=1i32}}
ret sum'''
        expected=lambda cond,x:max(cond,0)*x
    elif shape=='bitwise':
        body=f'let a:{ty}:=x&{c(31)};let b:{ty}:=a|{c(17)};ret x+{c(1)}'
        expected=lambda cond,x:x+1
    elif shape=='compare':
        body=f'let unused:=x=={c(0)};ret x+{c(1)}'
        expected=lambda cond,x:x+1
    elif shape=='live':
        body=f'let a:{ty}:=x+{c(5)};let b:{ty}:=a*{c(7)};ret b'
        expected=lambda cond,x:(x+5)*7
    elif shape=='overwrite':
        body=f'var y:{ty}:=x+{c(5)};y=x*{c(3)};ret y'
        expected=lambda cond,x:x*3
    elif shape=='call':
        body=f'let out:{ty}:=helper(x);let dead:{ty}:=x^{c(7)};ret out'
        expected=lambda cond,x:x+1
    else: raise ValueError(shape)
    helper=f'fn helper(x:{ty})->{ty} {{let unused:{ty}:=x*{c(9)};ret x+{c(1)}}}\n' if shape=='call' else ''
    return f'pub fn main()->i32 {{ret 0}}\nfn tested(c:i32,x:{ty})->{ty} {{{body}}}\n'+helper, expected


def executable(ssa,tmp,out):
    path=tmp/(out+'.ssa');path.write_bytes(ssa)
    r84.cmd(ROOT/'kru','ssa-machine',path,tmp/(out+'.machine'))
    dst=tmp/out
    r84.cmd(ROOT/'kru','machine-build',tmp/(out+'.machine'),dst)
    return dst.read_bytes()


def main():
    random_seed=880088
    rng=random.Random(random_seed)
    report={'seed':random_seed,'cases':[],'full_width_native_calls':0,'deleted_hir_records':0,'baseline_executable_bytes':0,'optimized_executable_bytes':0,'smaller_executables':0,'larger_executables':0,'trap_cases':[],'default_matches_r87':True}
    with tempfile.TemporaryDirectory(prefix='kru-r88-effects-') as w:
        tmp=Path(w)
        for ty in r84.TYPES:
            for shape in ('chain','branch','loop','bitwise','compare','live','overwrite','call'):
                src,expected=source(ty,shape)
                inp=tmp/'input.kru';inp.write_text(src)
                r84.cmd(ROOT/'kru','typed-hir',inp,tmp/'input.hir')
                h=(tmp/'input.hir').read_bytes()
                old=invocation(A.reference,h)
                new_normal=invocation(A.stage,h)
                assert new_normal==old,('normal compilation changed',ty,shape)
                new=invocation(A.stage,h,'--experimental-effects')
                assert invocation(A.stage,new)[:8]==b'KRMACH60'  # canonical replay
                assert nrec(new)<=nrec(old),(ty,shape,nrec(old),nrec(new))
                if shape=='chain': assert nrec(old)-nrec(new)>=5,(ty,shape)
                oldelf=executable(old,tmp,'oldelf')
                newelf=executable(new,tmp,'newelf')
                report['baseline_executable_bytes']+=len(oldelf)
                report['optimized_executable_bytes']+=len(newelf)
                report['smaller_executables']+=len(newelf)<len(oldelf)
                report['larger_executables']+=len(newelf)>len(oldelf)
                width=int(ty[1:]);mask=(1<<width)-1
                values=[(c,r84.norm(x,ty)) for c in (-3,-1,0,1,3,9) for x in (0,1,2,3,mask,1<<(width-1),(1<<(width-1))-1)]
                values += [(rng.randrange(-3,9),r84.norm(rng.getrandbits(width),ty)) for _ in range(90)]
                r84.native_check(newelf,oldelf,ty,expected,values)
                report['full_width_native_calls']+=2*len(values)
                delta=nrec(old)-nrec(new)
                report['deleted_hir_records']+=delta
                report['cases'].append({'type':ty,'shape':shape,'baseline_records':nrec(old),'pruned_records':nrec(new),'removed':delta,'baseline_executable_bytes':len(oldelf),'optimized_executable_bytes':len(newelf)})
                print('PASS',ty,shape,nrec(old),'->',nrec(new),flush=True)
        # Faults remain observable despite an unused destination. A delete
        # must never turn a code-101 trap into an ordinary return.
        for op,expression,expected_hir in (('division','x/(x-1u32)',36),('shift','x<<32u32',22)):
            src=f'''fn bad(x:u32)->u32 {{let dead:u32:={expression};ret x}}
pub fn main()->i32 {{let value:u32:=bad(1u32);ret 0}}
'''
            inp=tmp/'fault.kru';inp.write_text(src)
            r84.cmd(ROOT/'kru','typed-hir',inp,tmp/'fault.hir')
            h=(tmp/'fault.hir').read_bytes()
            old=invocation(A.reference,h);new=invocation(A.stage,h,'--experimental-effects')
            assert expected_hir in opcodes(old) and expected_hir in opcodes(new),(op,opcodes(new))
            for label,ssa in (('old',old),('new',new)):
                elf=executable(ssa,tmp,f'{label}-{op}')
                path=tmp/f'fault-{label}-{op}.elf';path.write_bytes(elf);path.chmod(0o755)
                p=subprocess.run([str(path)],capture_output=True,timeout=5)
                assert p.returncode==101 and b'kru:' in p.stderr,(op,label,p.returncode,p.stderr)
            report['trap_cases'].append(op)
            print('PASS retained runtime trap',op,flush=True)
        # Unknown flags do not turn optimization on.
        s=tmp/'input.kru';s.write_text(source('u64','chain')[0]);r84.cmd(ROOT/'kru','typed-hir',s,tmp/'unknown.hir')
        h=(tmp/'unknown.hir').read_bytes()
        assert invocation(A.stage,h,'--not-a-real-mode')==invocation(A.reference,h)
        # Malformed HIR is always rejected without an output artifact.
        corrupt=bytearray(h);nf=struct.unpack_from('<I',h,8)[0];corrupt[16+nf*8]=255
        invocation(A.stage,corrupt,'--experimental-effects',fail=True)
    A.report.parent.mkdir(parents=True,exist_ok=True)
    A.report.write_text(json.dumps(report,sort_keys=True,indent=2)+'\n')
    print('R88 PASS',len(report['cases']),'source cases',report['full_width_native_calls'],'native full-width comparisons',report['deleted_hir_records'],'IR records removed',flush=True)

if __name__=='__main__':main()
