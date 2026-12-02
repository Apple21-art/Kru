#!/usr/bin/env python3
"""R244: 16K-boundary SSA key-collision and native-CFG differential gate.
Production compiler remains freestanding x86-64 assembly. Python only runs tests.
"""
from __future__ import annotations
from pathlib import Path
import random, subprocess, tempfile, struct

ROOT = Path(__file__).resolve().parents[2]
BACK = ROOT/'kru-wide180'
CLI = ROOT/'kru'
OLD = ROOT/'tests/r244/r243-reference'

def run(*args, timeout=35):
    return subprocess.run([str(a) for a in args], cwd=ROOT, capture_output=True, timeout=timeout)

def ok(p, context):
    assert p.returncode == 0, (context, p.returncode, p.stderr[-1300:], p.stdout[-1000:])

def returns(exe: Path, expected: int, context: str):
    p = run(exe, timeout=10)
    assert p.returncode == expected % 256, (context, expected, p.returncode, p.stderr)

def script(n: int, kind: str, input_value: int, inc: int, threshold: int) -> tuple[str, int]:
    # Nonconstant helper argument keeps the arithmetic sequence live all the way
    # to x86 codegen; large Machine record count is not a constant-folding trick.
    core='fn f(n:i32)->i32 {var x:i32=n;\n' + (f'x=x+{inc};\n' * n)
    x=input_value+inc*n
    if kind == 'branch':
        core += f'if x>{threshold} {{x=x+7;}} else {{x=x-3;}} ret x;}}\n'
        x += 7 if x>threshold else -3
    elif kind == 'loop':
        core += 'for j in 0..3 {x=x+2;} ret x;}\n'
        x+=6
    elif kind == 'nested':
        core += 'for j in 0..3 {if x>0 {x=x+2;} else {x=x-1;}} ret x;}\n'
        for _ in range(3):x+=2 if x>0 else -1
    elif kind == 'double':
        core += f'if x>{threshold} {{x=x+9;}} else {{x=x-5;}} '
        x+=9 if x>threshold else -5
        core += f'if x>{threshold+6} {{x=x+3;}} else {{x=x-2;}} ret x;}}\n'
        x+=3 if x>threshold+6 else -2
    else:
        raise ValueError(kind)
    core += f'fn main()->i32 {{ret f({input_value});}}\n'
    return core,x

def check_three_modes(src:Path, target:Path, expected:int, key:str, compare: bool=True):
    for mode in ('default','ssa','legacy'):
        outfile=target.with_name(target.stem+f'.{mode}.elf')
        args=[src,outfile]
        if mode=='ssa':args.append('--ssa-cfg')
        elif mode=='legacy':args.append('--legacy')
        ok(run(BACK,*args),f'{key} {mode}')
        returns(outfile,expected,f'{key} {mode}')
    if compare:
        # Explicit SSA lowering must round-trip through its typed Machine packet.
        pkt=target.with_suffix('.krmach')
        ok(run(BACK,src,pkt,'--ssa-cfg-emit'),f'{key} emit')
        replay=target.with_name(target.stem+'.replay.elf')
        ok(run(BACK,pkt,replay),f'{key} replay')
        returns(replay,expected,f'{key} replay')

def main():
    rng = random.Random(0x2442026)
    with tempfile.TemporaryDirectory(prefix='kru-r244-') as td:
        d=Path(td); tests=0
        # R243 breaks explicit SSA-CFG just beyond the old 16K key boundary.
        large,expected=script(5500,'branch',3,1,100)
        src=d/'known-bug.kru';src.write_text(large)
        old=d/'r243-should-fail.elf'
        p=run(OLD,src,old,'--ssa-cfg')
        assert p.returncode != 0 and not old.exists(),(p.returncode,p.stderr)
        check_three_modes(src,d/'known-bug.elf',expected,'known-R243-collision')
        tests+=1;print('PASS R243-specific >16K SSA predecessor collision fixed',flush=True)
        # The old bit30 namespace collision begins at local record 16384.
        # Check both sides and all three CFG shapes, including values that
        # take different arms; a future constant-fold-only test would miss it.
        for n in (5400,5460,5500,5600,6000,8000,10000):
            for kind in ('branch','loop','nested'):
                inc=1
                arg=rng.choice((-5,0,3,97))
                threshold = rng.choice((100,n+arg-1,n+arg+2))
                source,answer=script(n,kind,arg,inc,threshold)
                src=d/f'{kind}_{n}.kru';src.write_text(source)
                check_three_modes(src,d/f'{kind}_{n}.elf',answer,f'{kind}:{n}',compare=n in (5460,5500,10000))
                tests+=1
        print('PASS 21 multi-mode large-CFG boundary comparisons',flush=True)
        for index in range(18):
            n=rng.randint(5470,10500)
            kind=rng.choice(('branch','loop','nested','double'))
            arg=rng.randint(-10,30)
            inc=rng.randint(1,3)
            threshold=rng.choice((200,n*inc+arg,n*inc+arg+5))
            source,expected=script(n,kind,arg,inc,threshold)
            src=d/f'random_{index}.kru';src.write_text(source)
            check_three_modes(src,d/f'random_{index}.elf',expected,f'generated:{index}',compare=index<5)
            tests+=1
        print('PASS 18 deterministic randomized large-CFG comparisons',flush=True)
        # Different function epochs and high global record IDs must not leak
        # the previous function's memo entries or collide with memory tokens.
        n=10000
        f=('fn f(n:i32)->i32 {var x:i32=n;\n'+'x=x+1;\n'*n+'if x>100 {x=x+7;} else {x=x-3;} ret x;}\n')
        g=('fn g(n:i32)->i32 {var x:i32=n;\n'+'x=x+1;\n'*n+'if x>100 {x=x+7;} else {x=x-3;} ret x;}\n')
        src=d/'two-big-cfgs.kru';src.write_text(f+g+'fn main()->i32 {ret g(f(3));}\n')
        expect=3+n+7+n+7
        check_three_modes(src,d/'two-big-cfgs.elf',expect,'multiple-high-global-records')
        packet=d/'high-global.krir32'
        ok(run(BACK,src,packet,'--emit-ir32'),'IR32 large-module export')
        raw=packet.read_bytes(); assert raw[:8]==b'KRMIR242'
        total=struct.unpack_from('<I',raw,12)[0]
        assert total>60000 and total<=65535,total
        replay=d/'large-ir32.elf'
        ok(run(BACK,packet,replay),'IR32 large-module replay')
        returns(replay,expect,'IR32 large module')
        tests+=1
        print('PASS two live CFG helpers >60,000 total records, SSA and IR32',flush=True)
        # Public CLI pin and debug path must retain equivalent behavior.
        src=d/'known-bug.kru'; p=d/'public.elf'
        ok(run(CLI,'ssa-cfg-build',src,p),'public driver SSA-CFG')
        returns(p,5510,'public SSA-CFG')
        dbg=d/'debug.elf';ok(run(BACK,src,dbg,'--debug'),'native debug')
        returns(dbg,5510,'native debug')
        tests+=1
        # A hard format limit still fails closed (not overwritten by new keying).
        too_big='fn main()->i32 {var x:i32=0;\n'+'x=x+1;\n'*10922+'ret x;}\n'
        src=d/'limit.kru';src.write_text(too_big)
        dest=d/'NO_PARTIAL.elf';p=run(BACK,src,dest,'--ssa-cfg')
        assert p.returncode!=0 and not dest.exists(),(p.returncode,p.stderr[-800:])
        tests+=1
        print(f'ALL PASS {tests} regression groups, including fail-closed record limit',flush=True)

if __name__=='__main__':main()
