#!/usr/bin/env python3
"""R124 protocol/ABI oracle. Development-only Python, no host tool in Kru builds.

KRMTYP62 appends F declared second-result tags to the original 273-byte
per-function scalar witnesses. Both ABI result slots must be independently
proven to be full-width integer values before native code is published.
"""
import argparse
import hashlib
from pathlib import Path
import random
import struct
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parents[2]
MACHINE=ROOT/'compiler/prebuilt/kru-machine37.elf'

def wire(functions, witnesses, second, magic=b'KRMACH62', trailer=b'KRMTYP62'):
    ops=[op for body,argc in functions for op in body]
    head=bytearray(magic + struct.pack('<II',len(functions),len(ops)))
    cursor=0
    for body,argc in functions:
        head.extend(struct.pack('<HHBBBB',cursor,len(body),argc,0,0,0))
        cursor+=len(body)
    for op in ops:head.extend(struct.pack('<BBBBI',*op))
    head.extend(trailer+struct.pack('<II',len(functions),len(ops)))
    for result,params,regs in witnesses:
        b=bytearray(273)
        b[0]=result
        b[1:1+len(params)]=bytes(params)
        for v,tag in regs.items():b[17+v]=tag
        head.extend(b)
    head.extend(bytes(second))
    return bytes(head)

def smoke(a=5,b=37,low=2,high=3,swap=False):
    # u64 full-width compared via EQ in both registers; result is a u64 boolean.
    # Test does not rely on the OS's 8-bit exit status to inspect pair data.
    ops=[(39,0,1,0,0),(1,2,0,0,a),(1,3,0,0,b),(9,4,0,2,0),
         (9,5,1,3,0),(26,6,4,5,0),(6,6,0,0,0)]
    callee=[(1,0,0,0,b if swap else a),(1,1,0,0,a if swap else b),
            (38,1,0,0,0) if swap else (38,0,1,0,0)]
    return wire([(ops,0),(callee,0)],
                [(3,[],{0:low,1:high,2:low,3:high,4:3,5:3,6:3}),
                 (low,[],{0:low,1:high})],[0,high])

def pressure(seed):
    rng=random.Random(seed)
    n=rng.randrange(14,40)
    main=[]
    def emit(op,d=0,x=0,y=0,imm=0):main.append((op,d,x,y,imm & 0xffffffff))
    # All registers used in this case are known typed u64. Stage arguments
    # through explicit MOVs, exactly as first-party typed SSA lowering does.
    values=[]
    for i in range(n):
        k=rng.randrange(1000,100000)
        values.append(k)
        emit(1,100+i,imm=k)
        emit(2,10+i,100+i,100+i)  # 2*k, keeps all live after the CALL
    low=rng.randrange(1,100000)
    high=rng.randrange(1,100000)
    shift1=rng.randrange(34,49)
    shift2=rng.randrange(34,49)
    emit(1,180,imm=1)
    emit(1,181,imm=shift1)
    emit(29,70,180,181)
    emit(1,182,imm=low)
    emit(28,70,70,182)
    emit(1,183,imm=shift2)
    emit(29,71,180,183)
    emit(1,184,imm=high)
    emit(28,71,71,184)
    emit(11,150,70)
    emit(11,151,71)
    emit(39,80,1,150,2)
    emit(9,90,80,70)
    emit(9,91,81,71)
    emit(26,92,90,91)
    emit(2,93,10,11)
    for i in range(2,n):emit(2,93,93,10+i)
    emit(1,200,imm=(2*sum(values)) & 0xffffffff)
    emit(9,94,93,200)
    emit(26,92,92,94)
    emit(6,92)
    # Return incoming two u64 arguments directly. Registers v0/1 are ABI tags.
    callee=[(38,0,1,0,0)]
    # All meaningful regs in the main are u64. The argument staging scratch
    # slots intentionally have tag 0, which remains part of the R58.8 contract.
    regmap={op[1]:3 for op in main if op[0] not in (6,39,11)}
    regmap.update({80:3,81:3,150:0,151:0,92:3})
    for op in main:
        if op[0] in (1,2,9,26,28,29) and op[1] not in (150,151):
            regmap[op[1]]=3
    # Avoid accidental 32-bit constant overflow in expected sum; our sum is < 8M.
    return wire([(main,0),(callee,2)],[(3,[],regmap),(3,[3,3],{0:3,1:3})],[0,3]), n

def strip_to_legacy(raw):
    assert raw[:8]==b'KRMACH62'
    f,n=struct.unpack_from('<II',raw,8)
    core=16+f*8+n*8
    return b'KRMACH31'+raw[8:core]

def compile_stage(stage,raw):
    p=subprocess.run([str(stage)],input=raw,capture_output=True,timeout=5)
    return p.returncode,p.stdout,p.stderr

def check(stage,src,expected,elf,desc):
    rc,out,err=compile_stage(stage,src)
    assert rc==0 and out.startswith(b'\x7fELF'),(desc,'compile',rc,err)
    elf.write_bytes(out);elf.chmod(0o700)
    run=subprocess.run([str(elf)],capture_output=True,timeout=5)
    assert run.returncode==expected,(desc,'execute',run.returncode,expected,run.stderr)
    return out

def reject(stage,src,label):
    rc,out,err=compile_stage(stage,src)
    assert rc!=0 and out==b'',(label,rc,len(out))


def main():
    cli=argparse.ArgumentParser()
    cli.add_argument('--machine',type=Path,default=MACHINE)
    cli.add_argument('--previous',type=Path)
    cli.add_argument('--cases',type=int,default=200)
    a=cli.parse_args()
    rng=random.Random(1240003)
    with tempfile.TemporaryDirectory(prefix='kru-r124-') as td:
        elf=Path(td)/'out.elf'
        # Typed wire emits EXACT identical ELF code to the older untyped wire.
        # This is also an independent check against a generated-code regression.
        for i in range(60):
            lo,hi=rng.choice([2,3]),rng.choice([2,3])
            first,second=rng.randrange(1,1<<28),rng.randrange(1,1<<28)
            src=smoke(first,second,lo,hi)
            result=check(a.machine,src,1,elf,'smoke-'+str(i))
            if a.previous is not None:
                assert result==check(a.previous,strip_to_legacy(src),1,elf,'old-'+str(i))
        shapes=set()
        for i in range(a.cases):
            src,n=pressure(1245000+i)
            out=check(a.machine,src,1,elf,f'pressure-{i}')
            shapes.add(hashlib.sha256(out).hexdigest())
            if a.previous is not None and i < 80:
                ref=check(a.previous,strip_to_legacy(src),1,elf,f'old-pressure-{i}')
                assert out==ref, (i,len(out),len(ref),'typed emission changed legacy ABI bytes')
        # Typed two-register sibling forwarding retains the R123 tail path.
        deep=[]
        for i in range(63):deep.append(([(39,0,i+1,0,0),(38,0,1,0,0)],0))
        deep.append(([(1,0,0,0,42),(1,1,0,0,99),(38,0,1,0,0)],0))
        deep_wire=wire(deep,[(3,[],{0:3,1:3}) for _ in range(64)],[3]*64)
        tail=check(a.machine,deep_wire,42,elf,'typed-64-tail')
        if a.previous is not None:
            old_tail=check(a.previous,strip_to_legacy(deep_wire),42,elf,'old-64-tail')
            assert tail==old_tail
        # Forged inputs must fail without writing even a partial ELF.
        valid=smoke()
        k=len(valid)
        ops=10
        sidecar_start=16+2*8+ops*8
        data_start=sidecar_start+16
        second_start=data_start+2*273
        mutations={
            'old-magic':(0,b'KRMACH60'),
            'old-sidecar':(sidecar_start,b'KRMTYP60'),
            'high-missing':(second_start+1,b'\x00'),
            'high-i32':(second_start+1,b'\x01'),
            'high-unknown':(second_start+1,b'\xff'),
            'scalar-falsely-pair':(second_start,b'\x02'),
            'low-type-i32':(data_start+273,b'\x01'),
            'caller-low-wrong':(data_start+17,b'\x03'),
            'caller-high-unknown':(data_start+18,b'\x00'),
            'caller-high-wrong':(data_start+18,b'\x02'),
            'callee-low-wrong':(data_start+273+17,b'\x03'),
            'callee-high-unknown':(data_start+273+18,b'\x00'),
            'ret-low-unknown':(data_start+273+17,b'\x00'),
        }
        for label,(offset,val) in mutations.items():
            bad=bytearray(valid);bad[offset:offset+len(val)]=val
            reject(a.machine,bytes(bad),label)
        reject(a.machine,valid[:-1],'truncated')
        reject(a.machine,valid+b'\0','trailing-data')
        # R123 untyped compatibility and R58 typed scalar remain separate.
        old=bytearray(valid)
        old[0:8]=b'KRMACH60'
        old[sidecar_start:sidecar_start+8]=b'KRMTYP60'
        old=old[:-2]  # only the original F*(273) scalar witnesses
        reject(a.machine,bytes(old),'legacy-typed-pair-failclosed')
        # KRMACH62 cannot spoof scalar return + second ABI tag.
        # A simple typed scalar witness uses KRMACH60 unchanged.
        scalar_ops=[(1,0,0,0,42),(6,0,0,0,0)]
        scalar=wire([(scalar_ops,0)],[(1,[],{0:1})],[0])
        check(a.machine,scalar,42,elf,'typed-scalar-in-62')
        assert a.cases>=1
        print(f'R124 typed two-GPR ABI PASS: 60 typed scalar-width cases, {a.cases} spill/full-64-bit cases, {len(mutations)+3} rejection cases, {len(shapes)} distinct ELF images')

if __name__=='__main__':main()
