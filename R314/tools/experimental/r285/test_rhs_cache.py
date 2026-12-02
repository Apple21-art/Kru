#!/usr/bin/env python3
"""Targeted independent R285 native RHS caching differential regression.
Compare actual ELF stdout bytes against unchanged R284 reference, exercising
GPR/XMM RHS reuse and cache invalidation at each generated CFG predecessor.
"""
from pathlib import Path
import random, struct, sys, tempfile
HERE=Path(__file__).resolve().parent
sys.path.insert(0,str(HERE))
from test_liveness import make_pair, extend, body_layout, make_packet, link, invoke_elf
ROOT=HERE.parents[2]
OLD=ROOT/'.kru-current/kru-ssa-machine'
NEW=HERE/'kru-ssa-machine-r285'
checks=0

def check(condition, why):
    global checks
    checks += 1
    if not condition:
        raise AssertionError(why)

def u64(x):return x & ((1<<64)-1)
def rawf(x):return struct.unpack('<Q',struct.pack('<d',x))[0]

def run(packet, td, label, expect=None, demand_smaller=False):
    before=link(OLD,packet);after=link(NEW,packet)
    check(before.returncode==after.returncode==0, (label,'link',before.returncode,after.returncode))
    original=invoke_elf(before.stdout,td)
    candidate=invoke_elf(after.stdout,td)
    check(original==candidate,(label,'ELF execution',hex(original),hex(candidate)))
    if expect is not None:
        check(candidate==expect,(label,'independent expected',hex(expect),hex(candidate)))
    check(len(after.stdout)<=len(before.stdout),(label,'code size regression',len(before.stdout),len(after.stdout)))
    if demand_smaller:check(len(after.stdout)<len(before.stdout),(label,'no improvement'))
    return len(before.stdout),len(after.stdout)

def build(n,bank,branch,op,seed=4,step=3,alternative=False):
    a,b,ids,count=make_pair(n,bank)
    if alternative:
        a=extend(a,[(50050,bank)]);b=extend(b,[(50050,bank)])
        ids={v:i+1 for i,(v,_) in enumerate(body_layout(a))}
        count=len(body_layout(a))
    vals=[0]*count
    vals[ids[80000]-1]=(rawf(float(seed)) if bank==2 else u64(seed))
    vals[ids[80001]-1]=branch
    if alternative:vals[ids[50050]-1]=(rawf(float(step)) if bank==2 else u64(step))
    def instructions(start):
        ops=[(1,ids[start],ids[80000],0)]
        for i in range(1,n):
            # Reuse the same source over many ops, with occasional
            # alternate source to force a real cache miss and reload.
            if alternative and i%13 in (0,1,2):
                rhs=ids[50050]
            else:
                rhs=ids[80000]
            ops.append((op,ids[start+i],ids[start+i-1],rhs))
        return ops
    ta=instructions(10000);fa=instructions(20000)
    return make_packet(a,b,vals,ids[80001],ids[90001],ta,fa)

def main():
    rng=random.Random(0xCACE285)
    sizes={}
    with tempfile.TemporaryDirectory() as td:
        for bank,op in [(1,2),(1,3),(1,4),(1,5),(1,6),(1,7),
                        (2,8),(2,9),(2,10),(2,11)]:
            for n in (2,3,7,24,64,128,256):
                for branch in (0,1):
                    seed=5 if bank==1 else 2.0
                    pkt=build(n,bank,branch,op,seed,alternative=True)
                    before,after=run(pkt,td,('opcode',op,'count',n,'branch',branch),demand_smaller=n>=24)
                    if n==256 and op in (2,8) and branch==1:sizes[f'{op}_{n}']=(before,after)
        # Randomized alternating RHS identity and values are checked by
        # execution, including negative integers and non-integer floats.
        for i in range(400):
            bank=rng.choice((1,2))
            op=rng.choice((2,3,4,5,6,7) if bank==1 else (8,9,10,11))
            n=rng.randrange(2,65)
            branch=rng.randrange(2)
            seed=rng.choice((-4,3,6,10)) if bank==1 else rng.choice((0.5,1.0,2.0,4.0))
            pkt=build(n,bank,branch,op,seed,rng.randrange(2,7),alternative=bool(rng.randrange(2)))
            run(pkt,td,('random',i))
        # Explicit branch-reset case: the source operand identity is the
        # same in both predecessor blocks, but they must each load it.
        for bank,op in ((1,2),(2,8)):
            for b in (0,1):
                pkt=build(80,bank,b,op,2,alternative=False)
                run(pkt,td,('cross-branch',bank,b),demand_smaller=True)
        # Reject invalid op sequences without publishing a partial ELF.
        valid=build(16,1,1,2,alternative=True)
        for _ in range(400):
            corrupt=bytearray(valid)
            idx=rng.randrange(len(corrupt))
            corrupt[idx]^=1 << rng.randrange(8)
            out=link(NEW,bytes(corrupt))
            check(out.returncode in (0,64) and (out.returncode==0 or not out.stdout),
                  ('malformed packet',out.returncode,len(out.stdout)))
    print(f'R285 RHS cache: {checks} assertions passed')
    for name,(before,after) in sizes.items():
        print(f'op={name}: {before} bytes baseline -> {after} bytes experimental')

if __name__=='__main__':main()
