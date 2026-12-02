#!/usr/bin/env python3
"""First-party CALL2/RET2 sibling-tail semantic and code-shape gates.

Only the test harness uses Python and the optional host disassembler.
"""
import argparse
from pathlib import Path
import struct
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]

def encode(functions):
    ops = [r for body, _ in functions for r in body]
    hdr = bytearray(b'KRMACH31' + struct.pack('<II',len(functions),len(ops)))
    index = 0
    for body,argc in functions:
        hdr += struct.pack('<HHBBBB', index,len(body),argc,0,0,0)
        index += len(body)
    for r in ops: hdr += struct.pack('<BBBBI',*r)
    return bytes(hdr)

def run_compiler(machine, src, path):
    p=subprocess.run([str(machine)], input=src,capture_output=True, timeout=7)
    assert p.returncode==0 and p.stdout.startswith(b'\x7fELF'), (p.returncode,p.stderr)
    path.write_bytes(p.stdout)
    path.chmod(0o700)
    return p.stdout

def run(path,args,exitcode):
    p=subprocess.run([str(path),*args], capture_output=True,timeout=7)
    assert p.returncode==exitcode, (path.name, args, p.returncode,exitcode,p.stderr)

def cases():
    deep=[]
    for i in range(63):
        deep.append(([(39,0,i+1,0,0),(38,0,1,0,0)],0))
    deep.append(([(1,0,0,0,42),(1,1,0,0,99),(38,0,1,0,0)],0))
    yield '64_forwarders',encode(deep),[((),42)]
    # An incoming control-flow edge can skip the CALL2 while reaching RET2;
    # optimizing the call may not change that other predecessor's semantics.
    branch=[(1,1,0,0,42),(1,2,0,0,99),(1,3,0,0,1),
            (9,4,0,3,0),(8,0,4,0,6),(39,1,1,0,0),(38,1,2,0,0)]
    callee=[(1,0,0,0,11),(1,1,0,0,23),(38,0,1,0,0)]
    yield 'branch_target_ret2',encode([(branch,1),(callee,0)]),[((),11),(('extra',),42)]
    # Flipped destination order must NOT be a tail-forwarding candidate.
    swap=[(39,0,1,0,0),(38,1,0,0,0)]
    yield 'swapped_return',encode([(swap,0),(callee,0)]),[((),23)]
    # Stack-passed seventh argument must retain a regular call and balanced frame.
    stack=[(1,10+i,0,0,42+i) for i in range(7)]
    stack += [(39,20,1,10,7),(38,20,21,0,0)]
    pair=[(38,0,6,0,0)]
    yield 'seven_arguments',encode([(stack,0),(pair,7)]),[((),42)]
    # An intervening move is observable, so tail eligibility is exact-adjacency only.
    staged=[(39,0,1,0,0),(11,2,0,0,0),(38,2,1,0,0)]
    yield 'nonadjacent',encode([(staged,0),(callee,0)]),[((),11)]

def main():
    p=argparse.ArgumentParser()
    p.add_argument('--machine',type=Path, default=ROOT/'compiler/prebuilt/kru-machine37.elf')
    p.add_argument('--previous',type=Path)
    args=p.parse_args()
    with tempfile.TemporaryDirectory(prefix='kru-tail-') as wd:
        temp=Path(wd)
        total=0
        for name,raw,checks in cases():
            elf=temp/(name+'.elf')
            new=run_compiler(args.machine,raw,elf)
            for argv,exitcode in checks:
                run(elf,argv,exitcode)
                total+=1
            if args.previous is not None:
                oldfile=temp/(name+'.old.elf')
                old=run_compiler(args.previous,raw,oldfile)
                # Not all unchanged cases will have a size difference; the
                # 64-forwarder chain must improve without changing behavior.
                for argv,exitcode in checks: run(oldfile,argv,exitcode)
                if name=='64_forwarders':
                    assert len(new)<len(old),(len(new),len(old))
                    print(f'64-forwarder output: {len(old)} -> {len(new)} bytes')
    print(f'R123 tail forwarding PASS: {total} executable branch/stack/swap/adjacency cases and 64 two-register forwarding layers')

if __name__=='__main__': main()
