#!/usr/bin/env python3
"""R276 opt-in loop-PHI SSA32 differential + independent execution oracles.

This is a host-side regression harness; the compiler pass itself is assembly.
Full IR32 ABI/type/definite-assignment validation precedes the new SSA pass.
"""
from pathlib import Path
import random
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
CLI = ROOT / '.kru-current' / 'kru'
COUNT = 0
PAIR = 'struct P{x:i32,y:i32}\n'


def check(value, why):
    global COUNT
    if not value:
        raise AssertionError(why)
    COUNT += 1


def run(*argv, timeout=20):
    return subprocess.run([str(a) for a in argv], cwd=ROOT, capture_output=True, timeout=timeout)


def success(directory, name, source, wanted, output=b''):
    src = directory / f'{name}.kru'
    src.write_text(source)
    artifacts = {}
    for mode in ('wide-native', 'ssa-pair-native'):
        exe = directory / f'{name}.{mode}.elf'
        p = run(CLI, mode, src, exe)
        check(p.returncode == 0, (name, mode, p.returncode, p.stderr[-450:]))
        check(exe.is_file(), (name, mode, 'missing ELF'))
        q = run(exe, timeout=4)
        check((q.returncode, q.stdout) == (wanted % 256, output),
              (name, mode, 'execution', q.returncode, q.stdout, wanted % 256, output))
        artifacts[mode] = exe.read_bytes()
    check(artifacts['wide-native'] == artifacts['ssa-pair-native'],
          (name, 'emitted bytes diverged'))


def reject(directory, name, source):
    sourcefile = directory / (name + '.kru')
    outfile = directory / (name + '.elf')
    sourcefile.write_text(source)
    outfile.unlink(missing_ok=True)
    p = run(CLI, 'ssa-pair-native', sourcefile, outfile)
    check(p.returncode > 0, (name, 'accepted unsupported input'))
    check(not outfile.exists(), (name, 'published invalid ELF'))


def make_sum(n):
    return (PAIR + 'fn f(n:i32)->P{var a:i32=0;for i in 0..n{a=a+i;}ret P{x:a,y:3};}\n'
            f'fn main()->i32{{let p:=f({n});ret p.x+p.y;}}')


def main():
    rng = random.Random(276)
    with tempfile.TemporaryDirectory(prefix='kru-r276-') as path:
        d = Path(path)
        for n in (0, 1, 2, 3, 4, 7, 16, 32):
            success(d, f'sum_{n}', make_sum(n), n*(n-1)//2 + 3)
        fixtures = (
            ('nested', PAIR + 'fn f(n:i32)->P{var x:i32=1;for i in 0..n{for j in 0..3{x=x+1;}}ret P{x:x,y:4};}\nfn main()->i32{let p:=f(3);ret p.x+p.y;}', 14, b''),
            ('while', PAIR + 'fn f(n:i32)->P{var x:i32=1;var i:i32=0;while i<n{x=x+i;i=i+1;}ret P{x:x,y:4};}\nfn main()->i32{let p:=f(3);ret p.x+p.y;}', 8, b''),
            ('early_return', PAIR + 'fn f(n:i32)->P{var a:i32=1;for i in 0..n{if i>3{ret P{x:a,y:4};}a=a+1;}ret P{x:a,y:3};}\nfn main()->i32{let p:=f(6);ret p.x+p.y;}', 9, b''),
            ('putc', PAIR + 'fn f(n:i32)->P{var a:i32=1;for i in 0..n{putc(65);a=a+1;}ret P{x:a,y:4};}\nfn main()->i32{let p:=f(3);ret p.x+p.y;}', 8, b'AAA'),
            ('loop_pair_call', PAIR + 'fn g(a:i32)->P{ret P{x:a+1,y:a+2};}\nfn f(n:i32)->P{var a:i32=1;for i in 0..n{let p:=g(i);a=a+p.x+p.y;}ret P{x:a,y:4};}\nfn main()->i32{let p:=f(5);ret p.x+p.y;}', 40, b''),
            ('repeated_pair_calls', PAIR + 'fn g(a:i32)->P{ret P{x:a+1,y:a+2};}\nfn f(n:i32)->P{var a:i32=0;for i in 0..n{let p:=g(a);a=p.x+p.y;}ret P{x:a,y:1};}\nfn main()->i32{let p:=f(3);ret p.x+p.y;}', 22, b''),
        )
        for name, src, result, stdout in fixtures:
            success(d, name, src, result, stdout)
        for ix in range(110):
            n = rng.randrange(0, 13)
            seed = rng.randrange(0, 8)
            step_a = rng.randrange(1, 4)
            step_b = rng.randrange(1, 4)
            limit = rng.randrange(0, 13)
            x, y = seed, 1
            for i in range(n):
                x += step_a if i < limit else step_b
                y += x
            src = (PAIR + f'fn f(n:i32)->P{{var x:i32={seed};var y:i32=1;'
                   f'for i in 0..n{{if i<{limit}{{x=x+{step_a};}}else{{x=x+{step_b};}}y=y+x;}}'
                   'ret P{x:x,y:y};}\n'
                   f'fn main()->i32{{let p:=f({n});ret p.x+p.y;}}')
            success(d, f'branch_carried_{ix}', src, x+y)
        for ix in range(40):
            n = rng.randrange(0, 12)
            initial = rng.randrange(0, 5)
            total = initial + sum((2*i+3) for i in range(n))
            src = (PAIR + 'fn g(a:i32)->P{ret P{x:a+1,y:a+2};}\n'
                   f'fn f(n:i32)->P{{var total:i32={initial};for i in 0..n{{'
                   'let p:=g(i);total=total+p.x+p.y;}ret P{x:total,y:1};}\n'
                   f'fn main()->i32{{let p:=f({n});ret p.x+p.y;}}')
            success(d, f'pair_carried_{ix}', src, total+1)
        for ix in range(20):
            outer = rng.randrange(0, 5)
            inner = rng.randrange(0, 5)
            n = 1 + outer*inner
            src = (PAIR + f'fn f()->P{{var v:i32=1;for i in 0..{outer}{{'
                   f'for j in 0..{inner}{{v=v+1;}}}}ret P{{x:v,y:9}};}}\n'
                   'fn main()->i32{let p:=f();ret p.x+p.y;}')
            success(d, f'nested_{ix}', src, n+9)
        reject(d, 'no_pair', 'fn main()->i32{var a:=0;for i in 0..4{a=a+1;}ret a;}')
        reject(d, 'owner', 'struct P{x:buffer,y:i32}\nfn f()->P{var b:=buf(8);for i in 0..2{}ret P{x:b,y:1};}\nfn main()->i32{ret 0;}')
        reject(d, 'bad_syntax', PAIR+'fn f(n:i32)->P{for i in 0..n{ret P{x:1,y:2};}\nfn main()->i32{ret 0;}')
        reject(d, 'unknown', PAIR+'fn f(n:i32)->P{var a:i32=1;for i in 0..n{a=a+1;}ret P{x:a,y:4};}\nfn main()->i32{let p:=f(4);ret p.z;}')
    print(f'R276 native cyclic CFG/SSA PHI differential: {COUNT} checks passed')

if __name__ == '__main__':
    main()
