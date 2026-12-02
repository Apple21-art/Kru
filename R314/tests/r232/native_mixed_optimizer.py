#!/usr/bin/env python3
"""R232: executable differential oracle for combined SIMD and scalar unrolling.

The compiler and generated programs are native ELF. Python is test-only.
All images are generated from Kru source in a fresh isolated directory.
"""
from pathlib import Path
from collections import Counter
import os
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
WIDE = Path(os.environ.get('KRU_R232_BIN', ROOT / 'kru-wide180')).resolve()
MIXED = (ROOT / 'benchmarks/r232/mixed_kernel.kru').read_text()


def compile_kru(src, exe, *flags):
    subprocess.run([WIDE, src, exe, '--ssa-cfg', '--baseline', *flags],
                   check=True, timeout=15, capture_output=True)


def machine(exe):
    return subprocess.check_output(
        ['objdump', '-D', '-b', 'binary', '-m', 'i386:x86-64',
         '--start-address=256', exe], text=True)


def exec_kru(exe, data):
    p = subprocess.run([exe], input=data, capture_output=True, timeout=5)
    return p.returncode, p.stdout, p.stderr


def compare(src, temp, label, inputs):
    source = temp / (label + '.kru')
    opt = temp / (label + '-opt.elf')
    scalar = temp / (label + '-scalar.elf')
    source.write_text(src)
    compile_kru(source, opt)
    compile_kru(source, scalar, '--scalar-loops')
    checks = 0
    for inp in inputs:
        left, right = exec_kru(opt, inp), exec_kru(scalar, inp)
        assert left == right, (label, inp, left, right)
        checks += 1
    return opt, scalar, checks


def many_scalar(count):
    program = 'fn main()->i32 { let n:i32=getc(); var x:i32=7;\n'
    for i in range(count):
        program += (f'var i{i}:i32=0; while i{i}<n {{ '
                    f'x=(x*5+13)<<4; x=x^i{i}; i{i}+=1; }}\n')
    return program + 'ret x; }\n'


def main():
    with tempfile.TemporaryDirectory(prefix='kru-r232-') as d:
        t = Path(d)
        # Input lengths include short prefixes, SIMD exact multiples, tails,
        # signed overflow boundaries and ordered out-of-bounds failures.
        cases = [bytes((n, m, v))
                 for n in (0, 1, 15, 16, 31, 32, 33, 64, 127, 159, 160, 161, 162, 255)
                 for m in (0, 1, 3, 7, 29, 255)
                 for v in (0, 1, 127, 255)]
        opt, scalar, checked = compare(MIXED, t, 'mixed-5', cases)
        o, s = machine(opt), machine(scalar)
        for opcode in ('punpcklbw', 'psadbw', 'movdqu'):
            assert opcode in o, ('missing SSE2 witness', opcode)
        assert o.count('shl    $0x4,') == 2
        assert o.count('shl    $0x5,') == 2
        assert 'psadbw' not in s and 'punpcklbw' not in s
        assert not s.count('shl    $0x4,') and not s.count('shl    $0x5,')

        # Mixed optimizer handles both selection orderings and intervening
        # unsupported loops, with a scalar reference for every input.
        reverse = '''fn main()->i32 {
            let n:i32=getc(); let v:i32=getc();
            var x:i32=3; var j:i32=0;
            while j<n { x=(x*5+13)<<4; x=x^j; j+=1; }
            let a:buffer=buf(161);
            for k in 0..n { a[k]=v; }
            var sum:i32=0; for z in 0..n { sum+=a[z]; }
            ret x+sum;
        }'''
        reverse_inputs = [bytes((n, v)) for n in (0,1,7,31,32,33,63,160,161,162,255)
                          for v in (0,1,127,255)]
        rev, _, c = compare(reverse, t, 'scalar-before-vector', reverse_inputs)
        checked += c
        assert machine(rev).count('shl    $0x4,') == 2
        assert 'psadbw' in machine(rev)

        # When the function has more than seven loops, pre-R232 unrolling
        # stopped altogether. R232 capped the entire function at 32 backedges;
        # R233 accepts up to 32 actual clones and leaves the remainder scalar.
        counts = Counter()
        for loops in (1, 7, 8, 16, 17, 24, 32, 33):
            prog = many_scalar(loops)
            inp = [bytes((n,)) for n in (0, 1, 2, 3, 7, 31, 127, 255)]
            compiled, _, c = compare(prog, t, f'many-{loops}', inp)
            checked += c
            shift_count = machine(compiled).count('shl    $0x4,')
            version = (ROOT / 'VERSION').read_text().strip()
            if version in ('R234', 'R235', 'R236', 'R237', 'R238'):
                # R234 dynamically limits emitted clone bytes across a function.
                assert loops <= shift_count <= loops + min(loops, 32), (loops, shift_count)
                if loops <= 16:
                    assert shift_count == 2*loops, (loops, shift_count)
                if loops >= 32:
                    assert shift_count < loops + 32, (loops, shift_count)
            else:
                expected = loops + (min(loops, 32) if version == 'R233' else (loops if loops <= 32 else 0))
                assert shift_count == expected, (loops, shift_count, expected)
            counts[loops] = shift_count

        # R232 allowed a maximum of 64 total edges; R233 accepts up to 64
        # candidate proofs and safely leaves any additional loops scalar.
        for fills in (16, 31, 63, 64, 80):
            src = ('fn main()->i32 { let a:buffer=buf(161); '
                   'let n:i32=getc(); let v:i32=getc();\n'
                   + 'for i in 0..n { a[i]=v; }\n'*fills
                   + 'var sum:i32=0; for j in 0..n { sum+=a[j]; } '
                   'ret sum; }\n')
            inputs = [bytes((n,v)) for n in (0,1,31,32,33,63,161,162,255)
                      for v in (0,7,255)]
            vec, _, c = compare(src, t, f'vector-{fills}', inputs)
            checked += c
            code = machine(vec)
            version = (ROOT / 'VERSION').read_text().strip()
            if version in ('R233', 'R234', 'R235', 'R236', 'R237', 'R238'):
                assert code.count('punpcklbw') == min(fills, 64), (fills, 'bounded SIMD fill count')
                assert ('psadbw' in code) == (fills + 1 <= 64), (fills, 'sum after selected prefixes')
            else:
                assert ('psadbw' in code) == (fills + 1 <= 64), (fills, 'legacy gate')

        # Build the same source through the public, pinned native driver;
        # no helper compiler is invoked and the release pin must match.
        direct = t / 'mixed-5-opt.elf'
        public = t / 'public.elf'
        subprocess.run([ROOT/'kru', 'wide-build', t/'mixed-5.kru', public,
                        '--baseline'], check=True, timeout=15)
        assert direct.read_bytes() == public.read_bytes()

        packet, replay = t/'mixed.krmach', t/'mixed-replay.elf'
        subprocess.run([ROOT/'kru', 'emit-ssa-machine', t/'mixed-5.kru', packet],
                       check=True, timeout=15)
        subprocess.run([ROOT/'kru', 'wide-build', packet, replay, '--baseline'],
                       check=True, timeout=15)
        assert direct.read_bytes() == replay.read_bytes(), 'typed Machine replay parity'

    print('R232/R233 mixed schedule: SSE2 fill/copy/sum + 2 scalar unrolls, '
          f'{checked} paired executions, 32 scalar/64 vector backedges, '
          'reversed loop ordering, trap/bounds, driver and Machine replay PASS')
    print('R232 unrolled shift counts:', dict(counts))


if __name__ == '__main__':
    main()
