#!/usr/bin/env python3
"""R246 genuine native IR32 lowering: interpreter parity + fail-closed checks.

This deliberately exercises the restricted integer-only wide code generator.
Python is a test oracle/packet constructor, NEVER a compiler runtime.
"""
from __future__ import annotations
import random, struct, subprocess, tempfile, pathlib, time, sys
ROOT=pathlib.Path(__file__).resolve().parents[2]
CLI=ROOT/'kru'
BACK=ROOT/'kru-wide180'
U32=(1<<32)-1; U64=(1<<64)-1

def rec(op:int,dst:int=0,a:int=0,b:int=0,imm:int=0,depth:int=0)->bytes:
    return struct.pack('<BBHIIII',op,depth,0,dst,a,b,imm&U32)

def packet(instructions:list[bytes], nregs:int, tag:int=1, *, ret_tag:int|None=None)->bytes:
    n=len(instructions)
    return (b'KRMIR242'+struct.pack('<II',1,n)+struct.pack('<IIII',0,n,0,0)+
            b''.join(instructions)+b'KRMTYP42'+struct.pack('<II',1,n)+
            bytes([tag if ret_tag is None else ret_tag])+bytes(16)+
            struct.pack('<I',nregs)+bytes([tag])*nregs+b'\0')

def invoke(d:pathlib.Path,payload:bytes,*,public:bool=True,force:bool=False, label:str='case'):
    inp=d/(label+'.krir32'); out=d/(label+'.elf')
    inp.write_bytes(payload)
    out.unlink(missing_ok=True)
    command=([str(CLI),'wide-native' if force else 'wide-build',str(inp),str(out)] if public
             else [str(BACK),str(inp),str(out)]+(['--wide-native'] if force else []))
    cp=subprocess.run(command,cwd=ROOT,timeout=20,capture_output=True)
    return cp,out

def expect_run(d,payload,exit_code:int,label,*,force=False,public=True):
    p,out=invoke(d,payload,force=force,public=public,label=label)
    assert p.returncode==0,(label,p.returncode,p.stderr.decode(errors='replace')[-500:])
    got=subprocess.run([str(out)],timeout=5,capture_output=True)
    assert got.returncode==(exit_code&255),(label,got.returncode,exit_code)
    return out.stat().st_size

def expect_reject(d,payload,label,*,force=True):
    p,out=invoke(d,payload,force=force,label=label)
    assert p.returncode!=0,(label,'unexpected acceptance')
    assert not out.exists(),(label,'partial published executable')
    assert b'IR32' in p.stderr or b'unsupported' in p.stderr,(label,p.stderr)

def random_case(rng,tag,high):
    maxval=U32 if tag==1 else U64
    ops=[]; known={}
    def const(v,x):
        ops.append(rec(1,v,imm=x&U32))
        known[v] = (x&U32 if tag==1 else (x&U32 if x<0x80000000 else (x|(~U32))&U64))
    base=70000 if high else 0
    const(base,rng.randrange(0,0x100000000))
    const(base+1,rng.randrange(0,0x100000000))
    for step in range(rng.randint(5,42)):
        d=base+2+step
        op=rng.choice([2,3,4,11,1,*( [19,20,21] if tag==1 else [26,27,28] )])
        if op==1:
            x=rng.randrange(0,0x100000000)
            const(d,x)
        elif op==11:
            a=rng.choice(list(known));ops.append(rec(11,d,a));known[d]=known[a]
        else:
            a,b=rng.choices(list(known),k=2)
            ops.append(rec(op,d,a,b))
            known[d]=({2:lambda x,y:x+y,3:lambda x,y:x-y,4:lambda x,y:x*y,
                        19:lambda x,y:x&y,20:lambda x,y:x^y,21:lambda x,y:x|y,
                        26:lambda x,y:x&y,27:lambda x,y:x^y,28:lambda x,y:x|y}[op](known[a],known[b]))&maxval
    final=len(ops)+base-1
    ops.append(rec(6,final))
    return packet(ops,final+1,tag),known[final]

def main():
    checks=0
    with tempfile.TemporaryDirectory(prefix='kru-r246-') as td:
        d=pathlib.Path(td)
        rng=random.Random(2462026)
        for tag in (1,2):
            for high in (False,True):
                for i in range(125):
                    payload,want=random_case(rng,tag,high)
                    expect_run(d,payload,want,f'random-{tag}-{high}-{i}',force=True,public=i%2==0)
                    checks+=1
        print(f'PASS {checks} 32-bit and 64-bit randomized integer oracles (includes virtual IDs >= 70,000)',flush=True)
        # Upper half constant and explicit 64-bit 0x1234567800000000 arithmetic.
        ops=[rec(25,70000,imm=0x12345678),rec(1,70001,imm=0x7fffffff),
             rec(2,70002,70000,70001),rec(6,70002)]
        expect_run(d,packet(ops,70003,2),0xff,'wide-upper-64',force=True)
        # Consecutive 70,000+ independent records are compiled and executed,
        # not just parsed; last register and return are above u16.
        def many(n:int):
            ins=[rec(1,i,imm=i^0x18d) for i in range(n)]
            ins.append(rec(6,n-1))
            return packet(ins,n+5),((n-1)^0x18d)&255
        for n in (65536,70000,100000,150000):
            payload,result=many(n)
            size=expect_run(d,payload,result,f'wide-{n}',force=False)
            print(f'PASS native codegen for {n+1:,} total records / {n+5:,} IDs, ELF={size:,} bytes',flush=True)
        # Every record in this 100K loop-free chain is genuinely live. No
        # shortcut of dead constants proves wide computation correctness.
        chain=[rec(1,0,imm=1)]
        for i in range(1,100000):
            chain.append(rec(2,i,i-1,0))
        chain.append(rec(6,99999))
        expect_run(d,packet(chain,100005),100000,'wide-dependent-chain',force=False)
        print('PASS native computation through 100,000 dependent records',flush=True)
        # Above-u16 branch targets and a loop with mutable, pre-initialized
        # counter/accumulator. Conditions branch when ZERO as legacy Machine IR.
        ins=[rec(1,0,imm=5),rec(1,1,imm=1),rec(1,2,imm=0)]
        ins += [rec(1,i+3,imm=i) for i in range(70000)]
        loop=len(ins)
        ins.extend([rec(2,2,2,0),rec(3,0,0,1),rec(8,a=0,imm=loop+4),
                    rec(7,imm=loop),rec(6,2)])
        expect_run(d,packet(ins,70005),15,'wide-loop',force=False)
        print('PASS 70K-record backward loop, forward conditional branch, high u32 jump targets',flush=True)
        # Positive nontrivial zero/nonzero branches, independent of i32 sign.
        for x in (0,1,0x80000000,0xffffffff):
            ins=[rec(1,0,imm=x),rec(1,1,imm=20),rec(1,2,imm=77),
                 rec(8,a=0,imm=5),rec(11,1,2),rec(6,1)]
            # if x==0 skip copy -> 20, else -> 77
            expect_run(d,packet(ins,3),20 if x==0 else 77,f'branch-{x}',force=True)
        print('PASS 4 conditional-branch values (zero and nonzero high-bit cases)',flush=True)
        for tag in (1,2):
            for i in range(48):
                n=rng.randrange(1,50000)
                ins=[rec(1,0,imm=n),rec(1,1,imm=1),rec(1,2,imm=0),
                     rec(2,2,2,0),rec(3,0,0,1),rec(8,a=0,imm=7),
                     rec(7,imm=3),rec(6,2)]
                expect_run(d,packet(ins,3,tag),n*(n+1)//2,
                           f'random-loop-{tag}-{i}',force=True)
        print('PASS 96 deterministic i32/i64 loop executions with randomized trip counts',flush=True)
        # Typed malformed packets must never publish an executable.
        valid=packet([rec(1,0,imm=22),rec(6,0)],2)
        data=[]
        def mutate(p,off,v):
            b=bytearray(p);b[off:off+len(v)]=v;return bytes(b)
        data.extend([('bad_magic',b'WRONGBAD'+valid[8:]),('truncated',valid[:-1]),
                     ('bad_counts',mutate(valid,12,struct.pack('<I',99999))),
                     ('bad_directory',mutate(valid,16,struct.pack('<I',1))),
                     ('no_return',packet([rec(1,0,imm=22),rec(1,1,imm=1)],2)),
                     ('unknown_opcode',packet([rec(1,0,imm=22),rec(105,1),rec(6,0)],2)),
                     ('unknown_tag',mutate(valid,len(valid)-3,b'\x0a')),
                     ('bad_ret_tag',packet([rec(1,0,imm=22),rec(6,0)],2,1,ret_tag=2)),
                     ('read_undefined',packet([rec(1,0,imm=22),rec(2,2,0,1),rec(6,2)],3)),
                     ('read_undefined_copy',packet([rec(11,1,0),rec(6,1)],2)),
                     ('dst_out_of_bounds',packet([rec(1,3,imm=22),rec(6,3)],3)),
                     ('invalid_depth',packet([rec(1,0,imm=22,depth=1),rec(6,0)],2)),
                     ('invalid_op25_tag',packet([rec(25,0,imm=7),rec(6,0)],2)),
                     ('two_functions',b'KRMIR242'+struct.pack('<II',2,2)+struct.pack('<IIIIIIII',0,1,0,0,1,1,0,0)+
                      rec(6,0)+rec(6,0)+b'KRMTYP42'+struct.pack('<II',2,2)+
                      (bytes([1])+bytes(16)+struct.pack('<I',1)+b'\x01\0')*2)])
        # Control-flow path could skip instruction that writes slot1: reject.
        ins=[rec(1,0,imm=0),rec(8,a=0,imm=3),rec(1,1,imm=44),rec(6,1)]
        data.append(('branch_uninitialized',packet(ins,2)))
        # Invalid branch targets past record_count and nonzero discarded fields.
        data.append(('branch_bad_target',packet([rec(1,0,imm=0),rec(8,a=0,imm=100),rec(6,0)],1)))
        data.append(('jump_bad_target',packet([rec(7,imm=99),rec(6,0)],1)))
        data.append(('unexpected_operand',packet([rec(1,0,a=1,imm=22),rec(6,0)],2)))
        for label,payload in data:
            expect_reject(d,payload,label)
        print(f'PASS {len(data)} fail-closed malformed/unsupported packet tests (no partial output)',flush=True)
        # Check R245 inspector and original small-source route remain working.
        src=d/'simple.kru';src.write_text('fn main()->i32 {ret 37;}\n')
        for cmd in ([str(CLI),'build',str(src),str(d/'source.elf')],
                    [str(BACK),str(src),str(d/'direct.elf')]):
            p=subprocess.run(cmd,cwd=ROOT,timeout=10,capture_output=True)
            assert p.returncode==0,(cmd,p.stderr)
            assert subprocess.run([cmd[-1]],timeout=3).returncode==37
        p=subprocess.run([str(CLI),'inspect-ir32',str(d/'wide-150000.krir32')],capture_output=True,timeout=10)
        assert p.returncode==0,p.stderr
        print('PASS original native source build, direct backend, and wide inspector',flush=True)
    print('R246 WIDE NATIVE: ALL SELECTED TESTS PASS',flush=True)
if __name__=='__main__':main()
