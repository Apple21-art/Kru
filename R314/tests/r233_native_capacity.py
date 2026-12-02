#!/usr/bin/env python3
"""R233 bounded selection: no all-or-nothing loss for huge loop collections.

Python is a differential oracle only: the compiler and generated code are
freestanding ELF built entirely from GNU as + ld and native assembly source.
"""
from pathlib import Path
import os
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
COMPILER = Path(os.environ.get('R233_BIN', ROOT / 'kru-wide180')).resolve()


def compile_src(src, where, *, scalar=False):
    where.write_text(src)
    target = where.with_suffix('.elf')
    command = [str(COMPILER), str(where), str(target), '--ssa-cfg', '--baseline']
    if scalar:
        command.append('--scalar-loops')
    subprocess.run(command, timeout=25, check=True, capture_output=True)
    return target


def assembly(exe):
    return subprocess.check_output(['objdump', '-D', '-b', 'binary', '-m', 'i386:x86-64',
                                    '--start-address=256', str(exe)], text=True)


def run(exe, data):
    p = subprocess.run([str(exe)], input=data, capture_output=True, timeout=8)
    return p.returncode, p.stdout, p.stderr


def paired(src, directory, name, inputs):
    left = compile_src(src, directory/f'{name}-opt.kru')
    right = compile_src(src, directory/f'{name}-plain.kru', scalar=True)
    for data in inputs:
        a, b = run(left, data), run(right, data)
        assert a == b, (name, data, a, b)
    return left, right, len(inputs)


def buffer_source(loops, *, prefix=0):
    # The ineligible prefix must be legal but not match the byte-buffer proof.
    src = 'fn main()->i32 {let a:buffer=buf(161);let n:i32=getc();let v:i32=getc();\n'
    src += 'var x:i32=1;\n'
    for i in range(prefix):
        src += f'var p{i}:i32=0;while p{i}<1 {{x=x+p{i};p{i}+=1;}}\n'
    src += 'for i in 0..n {a[i]=v;}\n'*loops
    src += 'var z:i32=0;for j in 0..n {z+=a[j];}ret z+x;}'
    return src


def scalar_source(loops, *, prefix=0):
    src = 'fn main()->i32 {let n:i32=getc();var x:i32=7;\n'
    for i in range(prefix):
        src += f'var p{i}:i32=0;while p{i}<1 {{ x=x+p{i};p{i}+=1; }}\n'
    for i in range(loops):
        src += f'var i{i}:i32=0;while i{i}<n {{x=(x*5+13)<<4;x=x^i{i};i{i}+=1;}}\n'
    return src+'ret x;}'


def main():
    executions = 0
    cases = [bytes((n,v)) for n in (0,1,31,32,33,64,127,161,162,255)
             for v in (0,1,7,127,255)]
    with tempfile.TemporaryDirectory(prefix='kru-r233-') as d:
        t=Path(d)
        # No BSS/worklist overflow, and no all-or-nothing function-size cliff.
        for fills in (1, 63, 64, 65, 81, 100):
            opt, scalar, count = paired(buffer_source(fills),t,f'buf{fills}',cases)
            executions += count
            code = assembly(opt)
            assert code.count('punpcklbw') == min(fills,64), (fills,'select count')
            assert code.count('psadbw') == (2 if fills+1 <=64 else 0), (fills,'sum cap')
            assert 'punpcklbw' not in assembly(scalar), (fills, 'scalar fallback')

        # Reject many short, non-vectorizable loops, but still discover eligible
        # byte loops that occur past the old 64-backedge scan threshold.
        opt, plain, count = paired(buffer_source(2,prefix=72),t,'late-simd',cases)
        executions += count
        code = assembly(opt)
        assert code.count('punpcklbw') == 2 and code.count('psadbw') == 2
        assert 'punpcklbw' not in assembly(plain)

        scalar_cases = [bytes((n,)) for n in (0,1,2,3,7,16,31,127,255)]
        for loops, prefix in ((1,0),(32,0),(33,0),(48,0),(80,0),(2,40)):
            opt, plain, count = paired(scalar_source(loops,prefix=prefix),t,
                                       f'scal{loops}-{prefix}',scalar_cases)
            executions += count
            shift_count=assembly(opt).count('shl    $0x4,')
            version=(ROOT/'VERSION').read_text().strip()
            if version in ('R234', 'R235', 'R236', 'R237', 'R238', 'R239', 'R240', 'R241'):
                assert loops <= shift_count <= loops+min(loops,32), (loops,prefix,shift_count)
                if loops <= 2:
                    assert shift_count == 2*loops
            else:
                assert shift_count == loops+min(loops,32), (loops,prefix,shift_count)
            assert assembly(plain).count('shl    $0x4,') == 0

        # Ensure persistent optimization state resets between functions.
        src = ("fn helper(n:i32,v:i32)->i32 {let a:buffer=buf(161);\n"
               + 'for i in 0..n {a[i]=v;}\n'*70
               + 'ret a[0];}\n'
               + 'fn main()->i32 {let n:i32=getc();let v:i32=getc();'
               'if n==0 {ret 0;}ret helper(n,v);}')
        opt, plain, count=paired(src,t,'helper',cases)
        executions += count
        assert assembly(opt).count('punpcklbw')==64

        # Release driver and source -> typed Machine packet roundtrip.
        src=t/'late-simd-opt.kru'
        direct=t/'late-simd-opt.elf'
        packet=t/'late.krmach'
        replay=t/'late-replay.elf'
        public=t/'late-public.elf'
        subprocess.run([str(ROOT/'kru'),'wide-build',str(src),str(public),'--baseline'],
                       check=True,timeout=25,capture_output=True)
        assert direct.read_bytes() == public.read_bytes(), 'pinned native driver parity'
        subprocess.run([str(ROOT/'kru'),'emit-ssa-machine',str(src),str(packet)],
                       check=True,timeout=25,capture_output=True)
        subprocess.run([str(ROOT/'kru'),'wide-build',str(packet),str(replay),'--baseline'],
                       check=True,timeout=25,capture_output=True)
        assert direct.read_bytes() == replay.read_bytes(), 'typed Machine replay parity'

    print(f'R233: {executions} optimized-vs-scalar paired executions, 64 SIMD / 32 scalar '
          'accepted-loop budget, late discovery, bounds/traps, multi-function '
          'reset, public driver, typed Machine replay PASS')

if __name__=='__main__':
    main()
