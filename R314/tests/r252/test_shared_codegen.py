#!/usr/bin/env python3
"""R252 selective outlining / definite-assignment regression on real IR32.

Host Python constructs deliberately adversarial native IR packets; the
executables and compiler are all freestanding x86-64 assembler output.
"""
import sys, tempfile, subprocess, collections
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from test_wide_hardening import packet, rec, KRU, call

C=collections.Counter()


def compile_run(d, name, records, tags, expected=None, malformed=False):
    inp=d/(name+'.krir32');out=d/(name+'.elf')
    inp.write_bytes(packet(records,tags));out.unlink(missing_ok=True)
    p=call(KRU,'wide-native',inp,out)
    if malformed:
        assert p.returncode!=0 and not out.exists() and p.returncode>=0,(name,p.stderr)
        C['fail-closed CFG samples']+=1
        return 0
    assert p.returncode==0 and out.exists(),(name,p.returncode,p.stderr[-200:])
    result=call(out)
    assert result.returncode==(expected&255),(name,result.returncode,expected,result.stderr)
    assert not result.stderr,(name,'unexpected stderr')
    C['semantic regression']+=1
    return out.stat().st_size


def test_count(d, op, tag, n, value):
    rs=[rec(1,0,imm=value),rec(1,1,imm=0)];prev=1
    for k in range(n):
        target=2+2*k
        rs.extend((rec(op,target,0),rec(2,target+1,prev,target)))
        prev=target+1
    rs.append(rec(6,prev))
    width=32 if tag==4 else 64
    expected={80:value.bit_count(),81:value.bit_count(),
              82:width if value==0 else (value&-value).bit_length()-1,
              83:width if value==0 else (value&-value).bit_length()-1,
              96:width-value.bit_length(),97:width-value.bit_length()}[op]*n
    return compile_run(d,f'outlined-{op}-{value}-{n}',rs,[tag,1]+[1]*(2*n),expected)


def test_join(d,op,tag,missing=False):
    # condition=1; then source value=3; else=7; both branches define dst 2
    # via a unary bit-count op. The verifier must prove destination 2 is
    # initialized along *every* CFG predecessor before RET.
    rs=[rec(1,0,imm=1),rec(8,a=0,imm=5),
        rec(1,1,imm=3),rec(op,2,1),rec(7,imm=7),
        rec(1,1,imm=7),rec(op,2,1) if not missing else rec(11,1,1),rec(6,2)]
    value=3
    if op in (80,81): result=value.bit_count()
    elif op in (82,83): result=0
    else: result=(32 if tag==4 else 64)-value.bit_length()
    compile_run(d,f'join-{op}-missing{missing}',rs,[1,tag,1],result,malformed=missing)
    C['CFG branch join checked']+=1


def main():
    with tempfile.TemporaryDirectory(prefix='kru-r252-outlining-') as td:
        d=Path(td)
        ops=[(80,4),(81,3),(82,4),(83,3),(96,4),(97,3)]
        for op,tag in ops:
            for value in (0,1,255):
                for n in (1,2,3,5,6,7,10,20):
                    test_count(d,op,tag,n,value)
                    C['helper outline thresholds']+=1
            test_join(d,op,tag)
            test_join(d,op,tag,missing=True)
        # Real code-size regression: 10 linked POPCNT32s were 1277 bytes
        # before outlining. Current ELF is 874 bytes; allow modest layout
        # changes while still requiring a real 100+ byte improvement.
        size=test_count(d,80,4,10,255)
        assert size < 1177,('selective outlining disabled',size)
        print('R252 SELECTIVE OUTLINING PASS',dict(C),'checks',sum(C.values()),
              'ten-popcount generated ELF:',size,'bytes')

if __name__=='__main__':main()
