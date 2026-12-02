#!/usr/bin/env python3
"""R176: Machine IR vs emitted ELF, CFG join, spills, calls, and mutations.

Uses a separately implemented virtual-register interpreter and exact opcode
arithmetic; no generated executable or compiler output is an expected-value
oracle. Runs a pinned native compiler with PATH deliberately disabled.
"""
import json
import os
from pathlib import Path
import random
import struct
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / 'tools/development'))
from verify_machine176 import InvalidMachine, Program

KRU = ROOT / 'kru'
ENV = {**os.environ, 'PATH': '/nonexistent'}
RNG = random.Random(0x176BADC0)
R = lambda op, dst=0, left=0, right=0, imm=0: struct.pack('<BBBBI', op, dst, left, right, imm & 0xffffffff)


def pack(bodies, argc=None, regtags=None, returns=None):
    """Independent pack writer; not the production SSA serializer."""
    argc = argc or [0] * len(bodies)
    regtags = regtags or [{} for _ in bodies]
    returns = returns or [1]*len(bodies)
    d = bytearray()
    code = bytearray()
    pos = 0
    for b, arguments in zip(bodies, argc):
        assert 1 <= len(b) <= 511
        d += struct.pack('<HHI', pos, len(b), arguments)
        code += b''.join(b)
        pos += len(b)
    w = bytearray()
    for b, arguments, tags, rtag in zip(bodies, argc, regtags, returns):
        known = bytearray(256)
        # Fixture registers are i32 unless explicit tags override the default.
        for rec in b:
            op, dest, left, right, imm = struct.unpack('<BBBBI', rec)
            if op not in (7, 8):
                known[dest] = 1
            if op == 5:
                for i in range(right, right+imm):
                    known[i] = 1
            if op in (6, 8) or op not in (1, 7, 5):
                known[left] = 1
            if op not in (1, 6, 7, 8, 11, 5):
                known[right] = 1
        for i in range(arguments):
            known[i] = 1
        for register, kind in tags.items():
            known[register] = kind
        w += bytes([rtag]) + bytes(known[:arguments]) + bytes(16-arguments) + bytes(known)
    header = b'KRMAC161' + struct.pack('<II', len(bodies), pos)
    return header + d + code + b'KRMTYP62' + struct.pack('<II', len(bodies), pos) + w + bytes(len(bodies))


def const(value=42):
    return [R(1, 0, imm=value), R(6, 0)]


def high_pressure(n, start=1):
    """Keep N independent values alive until the reduction starts."""
    out = [R(1, i, imm=start+i) for i in range(n)]
    accum = n
    out.append(R(15, accum, 0, 1))
    for i in range(2, n):
        out.append(R(15, accum, accum, i))
    out.append(R(6, accum))
    return out, sum(start + i for i in range(n)) & 255


def diamond(value, left_val, right_val):
    # main calls f(value); f returns left_val if x<4, otherwise right_val.
    main = [R(1, 0, imm=value), R(11, 1, 0), R(5, 2, 1, 1, 1), R(6, 2)]
    f = [R(1, 1, imm=4), R(12, 2, 0, 1), R(8, left=2, imm=len(main)+6),
         R(1, 3, imm=left_val), R(11, 4, 3), R(7, imm=len(main)+8),
         R(1, 5, imm=right_val), R(11, 4, 5), R(6, 4)]
    return [main, f], (left_val if value < 4 else right_val) & 255


def loop(limit):
    body = [R(1, 0, imm=0), R(1, 1, imm=0), R(1, 2, imm=1),
            R(1, 3, imm=limit), R(12, 4, 0, 3), R(8, left=4, imm=9),
            R(15, 1, 1, 0), R(15, 0, 0, 2), R(7, imm=4), R(6, 1)]
    return [body], sum(range(limit)) & 255


def live_across_call(argcount=16):
    inputs = [R(1, i, imm=i+1) for i in range(argcount)]
    staged = [R(11, 20+i, i) for i in range(argcount)]
    main = inputs + staged + [R(5, 40, 1, 20, argcount), R(6, 40)]
    callee = [R(5, 20, 2, 0, 0), R(11, 21, 0)]
    for i in range(1, argcount):
        callee.append(R(15, 21, 21, i))
    callee += [R(15, 21, 21, 20), R(6, 21)]
    return [main, callee, const(7)], (sum(range(1,argcount+1)) + 7) & 255, [0, argcount, 0]




def wide_comparison(a, b, signed=True):
    """Observe the high 32 bits via a signed or unsigned 64-bit compare."""
    kind = 2 if signed else 3
    op = 24 if signed else 33
    body = [R(1, 0, imm=a), R(1, 1, imm=b),
            R(op, 2, 0, 1), R(6, 2)]
    left = struct.unpack('<i', struct.pack('<I', a & 0xffffffff))[0]
    right = struct.unpack('<i', struct.pack('<I', b & 0xffffffff))[0]
    if not signed:
        left &= (1 << 64) - 1
        right &= (1 << 64) - 1
    return [body], int(left < right), [{0:kind, 1:kind, 2:kind}], [kind]



def wide_arithmetic(a,b,c,operation):
    """Observe full-width integer arithmetic through a signed compare."""
    body=[R(1,0,imm=a),R(1,1,imm=b),R(operation,2,0,1),
          R(1,3,imm=c),R(24,4,2,3),R(6,4)]
    sign32=lambda v: (v & 0xffffffff) - (1 << 32) if v & (1 << 31) else v & 0xffffffff
    lhs,rhs,cmp=map(sign32,(a,b,c))
    value={2:lhs+rhs,3:lhs-rhs,4:lhs*rhs}[operation] & ((1 << 64)-1)
    signed=value-(1 << 64) if value & (1 << 63) else value
    return [body],int(signed < cmp),[{i:2 for i in range(5)}],[2]

def run(binary, timeout=3):
    p = subprocess.run([str(binary)], capture_output=True, timeout=timeout, env=ENV)
    return p.returncode, p.stderr


def test():
    tests = []
    tests.append(('literal', [const(42)], 42, None))
    for n in (8, 16, 32, 64, 96, 128, 180, 220):
        body, want = high_pressure(n)
        tests.append((f'pressure_{n}', [body], want, None))
    for n in (0, 1, 2, 3, 4, 5, 9, 15, 41, 73):
        tests.append((f'loop_{n}', *loop(n), None))
    for x in (0, 3, 4, 5, 9):
        for a,b in ((21,42),(13,17)):
            bodies, want = diamond(x,a,b)
            tests.append((f'diamond_{x}_{a}_{b}',bodies,want,[0,1]))
    bodies, want, argc = live_across_call()
    tests.append(('live_across_16_args',bodies,want,argc))
    for signed in (False, True):
        for i in range(120):
            a=RNG.randrange(0, 1 << 32)
            b=RNG.randrange(0, 1 << 32)
            wide,want,tags,ret=wide_comparison(a,b,signed)
            tests.append((f'wide_{signed}_{i}',wide,want,None,tags,ret))
    for trial in range(120):
        a=RNG.randrange(0, 1 << 32)
        b=RNG.randrange(0, 1 << 32)
        c=RNG.randrange(0, 1 << 32)
        wide,want,tags,ret=wide_arithmetic(a,b,c,(2,3,4)[trial%3])
        tests.append((f'wide_arith_{trial}',wide,want,None,tags,ret))
    for trial in range(260):
        count = RNG.randrange(5,160)
        start = RNG.randrange(1,1024)
        body,want = high_pressure(count,start)
        tests.append((f'random_pressure_{trial}',[body],want,None))
    for trial in range(140):
        x=RNG.randrange(0,11)
        a=RNG.randrange(0,256)
        b=RNG.randrange(0,256)
        bodies,want=diamond(x,a,b)
        tests.append((f'random_diamond_{trial}',bodies,want,[0,1]))
    outcomes = {'cases':0,'paired_checks':0,'mutations_rejected':0,'max_live':0,'max_records':0,
                'cases_by_type':{},'errors':[]}
    with tempfile.TemporaryDirectory(prefix='kru-r176-') as td:
        td=Path(td)
        src, elf = td/'machine.krmach', td/'program'
        for item in tests:
            name,bodies,want,argc,*rest=item
            packet=pack(bodies,argc,rest[0] if rest else None,rest[1] if len(rest)>1 else None)
            program=Program(packet)
            predicted=program.evaluate()
            assert predicted==want,(name,predicted,want)
            src.write_bytes(packet)
            result=subprocess.run([str(KRU),'machine-build',str(src),str(elf)],
                                  env=ENV,capture_output=True,timeout=15)
            assert result.returncode==0,(name,result.stderr.decode(errors='replace'))
            elf.chmod(0o700)
            observed, stderr=run(elf)
            assert observed==predicted,(name,observed,predicted,stderr)
            outcomes['cases']+=1
            outcomes['paired_checks']+=2
            outcomes['max_live']=max(outcomes['max_live'],program.describe()['peak_live'])
            outcomes['max_records']=max(outcomes['max_records'],program.describe()['record_count'])
            category=name.split('_')[0]
            outcomes['cases_by_type'][category]=outcomes['cases_by_type'].get(category,0)+1
        # Mutations represent a missing predecessor copy, a bad virtual-register
        # read, and an invalid branch edge. The independent static checker must
        # reject each, even before native emission.
        body,want=diamond(9,18,37)
        unmodified=pack(body,[0,1]); Program(unmodified)
        mutant=bytearray(unmodified)
        rec_start=16+16
        # In the else branch the copy into join register 4 reads v99 (undefined).
        target=rec_start+(len(body[0])+7)*8+2
        mutant[target]=99
        for title,data in [('missing_edge_copy',bytes(mutant))]:
            try:Program(data)
            except InvalidMachine:outcomes['mutations_rejected']+=1
            else:raise AssertionError(f'accepted mutation: {title}')
        mutant=bytearray(unmodified)
        # A conditional branch now jumps directly to the join before v4 exists.
        branch_rec=len(body[0])+2
        struct.pack_into('<I',mutant,rec_start+branch_rec*8+4,len(body[0])+8)
        try:Program(mutant)
        except InvalidMachine:outcomes['mutations_rejected']+=1
        else:raise AssertionError('accepted control-flow mutation')
        mutant=bytearray(unmodified)
        # Corrupt call argc from 1 to 2 without changing the callee signature.
        struct.pack_into('<I',mutant,rec_start+2*8+4,2)
        try:Program(mutant)
        except InvalidMachine:outcomes['mutations_rejected']+=1
        else:raise AssertionError('accepted call ABI mutation')
        mutant=bytearray(unmodified)
        # Break the immediate pre-call MOV witness without touching its sources.
        mutant[rec_start+1*8+1]=3  # wrong staging destination (expected v1)
        try:Program(mutant)
        except InvalidMachine:outcomes['mutations_rejected']+=1
        else:raise AssertionError('accepted call staging mutation')
        # Independent executable mutation. A changed CONST immediate must be
        # detected by comparing emitted native behavior to immutable IR oracle.
        packet=pack([const(42)])
        src.write_bytes(packet)
        p=subprocess.run([str(KRU),'machine-build',str(src),str(elf)],env=ENV,
                         capture_output=True,timeout=15)
        assert p.returncode==0,p.stderr
        original=elf.read_bytes()
        # Mutation in text, not metadata. Find the distinctive immediate 42 in
        # a mov-immediate instruction; choose the first candidate whose native
        # return differs. No claim that every byte mutation is meaningful.
        mismatch=False
        for i in range(120,len(original)-5):
            if original[i:i+5] != b'\xb8\x2a\x00\x00\x00':
                continue
            damaged=bytearray(original)
            damaged[i+1]=43
            elf.write_bytes(damaged)
            elf.chmod(0o700)
            got,_=run(elf)
            if got==43:
                mismatch=True
                outcomes['mutations_rejected']+=1
                break
        # The alternative compact form is mov eax,imm32 with REX prefix; when
        # a different backend form is used, still require one changed output.
        if not mismatch:
            for i in range(120,len(original)-6):
                if original[i:i+6] != b'\x48\xc7\xc0\x2a\x00\x00':
                    continue
                damaged=bytearray(original)
                damaged[i+3]=43
                elf.write_bytes(damaged)
                elf.chmod(0o700)
                got,_=run(elf)
                if got==43:
                    mismatch=True
                    outcomes['mutations_rejected']+=1
                    break
        if not mismatch:
            outcomes['errors'].append('native byte-mutation test unsupported by current emitter pattern')
    print(json.dumps(outcomes,indent=2,sort_keys=True))
    assert not outcomes['errors'], outcomes['errors']
    assert outcomes['mutations_rejected']==5
    return outcomes


if __name__=='__main__':
    test()
