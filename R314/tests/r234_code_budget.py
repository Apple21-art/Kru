#!/usr/bin/env python3
"""R234 size-conscious native unrolling verification.

All compiler and generated-code work happens in freestanding x86-64 ELF;
Python here is only an offline differential and ISA inspection harness.
"""
from pathlib import Path
import os
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
WIDE = Path(os.environ.get('R234_BIN', ROOT/'kru-wide180')).resolve()


def compile_src(source: Path, out: Path, *flags):
    proc = subprocess.run([str(WIDE), str(source), str(out), '--ssa-cfg', '--baseline', *flags],
                          timeout=35, capture_output=True)
    assert proc.returncode == 0, (source, flags, proc.stderr.decode(errors='replace'))
    return out


def asm(exe):
    return subprocess.check_output(['objdump', '-D', '-b', 'binary', '-m',
                                    'i386:x86-64', '--start-address=256', str(exe)],
                                   text=True, timeout=20)


def execute(exe, data):
    proc = subprocess.run([str(exe)], input=data, timeout=10, capture_output=True)
    return proc.returncode, proc.stdout, proc.stderr


def source_loop(i, repeated=1):
    return (f'var i{i}:i32=0;while i{i}<n {{ '
            + 'x=(x*5+13)<<4; '*repeated + f'x=x^i{i};i{i}+=1;}}')


def check(t, name, source, inputs, count_balanced=None, count_aggressive=None):
    path=t/(name+'.kru')
    path.write_text(source)
    normal=compile_src(path,t/(name+'-balanced.elf'))
    speed=compile_src(path,t/(name+'-aggressive.elf'),'--aggressive-loops')
    scalar=compile_src(path,t/(name+'-scalar.elf'),'--scalar-loops')
    ncode,scode=asm(normal),asm(speed)
    if count_balanced is not None:
        got=ncode.count('shl    $0x4,')
        assert got==count_balanced,(name,'balanced clone witness',got,count_balanced)
    if count_aggressive is not None:
        got=scode.count('shl    $0x4,')
        assert got==count_aggressive,(name,'aggressive clone witness',got,count_aggressive)
    for data in inputs:
        results=[execute(exe,data) for exe in (normal,speed,scalar)]
        assert results[0]==results[1]==results[2],(name,data,results)
    return path,normal,speed,scalar,len(inputs)


def main():
    paired=0
    with tempfile.TemporaryDirectory(prefix='kru-r234-') as td:
        t=Path(td)
        head='fn main()->i32 {let n:i32=getc();var x:i32=7;'
        tail='ret x;}'
        inputs=[bytes((v,)) for v in (0,1,2,3,7,16,31,63,127,255)]
        # Four arithmetic blocks form a >256-byte eligible duplicate; the
        # single original still executes normally and the proof isn't lost.
        src=head+source_loop(0,4)+tail
        _,normal,speed,_,n=check(t,'oversized-single',src,inputs,4,8)
        paired+=n
        assert normal.stat().st_size < speed.stat().st_size
        # Rejected candidate must advance the scalar optimizer's cursor.
        src=head+source_loop(0,4)+source_loop(1,1)+tail
        _,normal,speed,_,n=check(t,'oversized-then-small',src,inputs,6,10)
        paired+=n
        assert normal.stat().st_size < speed.stat().st_size
        # At the function's aggregate 3072-byte clone limit, subsequent
        # loop bodies remain scalar; aggressive mode retains up to 32 clones.
        many=head+''.join(source_loop(k,1) for k in range(40))+tail
        path,normal,speed,_,n=check(t,'forty-small',many,inputs,65,72)
        paired+=n
        assert normal.stat().st_size < speed.stat().st_size
        reduction=speed.stat().st_size-normal.stat().st_size
        assert reduction > 500, (reduction,normal.stat().st_size,speed.stat().st_size)
        # SIMD prefix is intentionally independent of the scalar byte budget.
        src=('fn main()->i32 {let b:buffer=buf(161);let n:i32=getc();'
             'for j in 0..n {b[j]=113;} var x:i32=7;'
             + source_loop(0,4)+source_loop(1,1)
             + 'var z:i32=0;for k in 0..n {z+=b[k];}ret x+z;}')
        path,normal,speed,scalar,n=check(t,'mixed-simd-budget',src,inputs,6,10)
        paired+=n
        assert 'punpcklbw' in asm(normal) and 'psadbw' in asm(normal)
        assert 'punpcklbw' not in asm(scalar)
        # Native public CLI must preserve flags and pinned backend identity.
        for flag,label,expected in (('', 'balanced',normal),
                                    ('--aggressive-loops','aggressive',speed)):
            output=t/('public-'+label+'.elf')
            cmd=[str(ROOT/'kru'),'wide-build',str(path),str(output),'--baseline']
            if flag: cmd.append(flag)
            subprocess.run(cmd,timeout=20,check=True,capture_output=True)
            assert output.read_bytes()==expected.read_bytes(),label
        ir=t/'mixed.krmach'
        subprocess.run([str(ROOT/'kru'),'emit-ssa-machine',str(path),str(ir)],
                       timeout=20,check=True,capture_output=True)
        for flag,label,expected in (('', 'balanced',normal),
                                    ('--aggressive-loops','aggressive',speed)):
            output=t/('replay-'+label+'.elf')
            cmd=[str(ROOT/'kru'),'wide-build',str(ir),str(output),'--baseline']
            if flag: cmd.append(flag)
            subprocess.run(cmd,timeout=20,check=True,capture_output=True)
            assert output.read_bytes()==expected.read_bytes(),(label,'Machine replay')
        # Malformed option must be rejected; don't silently ignore flags.
        bad=subprocess.run([str(WIDE),str(path),str(t/'invalid.elf'),
                            '--ssa-cfg','--aggressive-loop'],capture_output=True,timeout=20)
        assert bad.returncode!=0
        print(f'R234: {paired*3} ELF executions across balanced, aggressive and scalar '
              f'modes ({paired} input vectors); {reduction} generated bytes saved '
              'on 40-loop fixture; skip-next, SIMD coexistence, CLI pin, typed replay PASS')

if __name__=='__main__':
    main()
