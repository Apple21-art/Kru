#!/usr/bin/env python3
"""R277 SSA-demand-root to Machine-emission differential tests.

The production compiler and optimizer are x86-64 assembly. This is an offline
host-side differential test, not a component of Kru compilation.
"""
from pathlib import Path
import importlib.util
import random
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
CLI = ROOT / '.kru-current' / 'kru'
CHECKS = 0
IMPROVEMENTS = 0


def check(ok, info):
    global CHECKS
    CHECKS += 1
    if not ok:
        raise AssertionError(info)


def invoke(*parts):
    return subprocess.run([str(x) for x in parts], cwd=ROOT, capture_output=True, timeout=10)


def compare(directory, name, src, expected, stdout=b''):
    global IMPROVEMENTS
    source = directory / (name + '.kru')
    source.write_text(src)
    out = directory / (name + '.dce.elf')
    baseline = directory / (name + '.base.elf')
    for mode, target in (('ssa-pair-native', baseline), ('ssa-dce-native', out)):
        result = invoke(CLI, mode, source, target)
        check(result.returncode == 0, (name, mode, result.returncode, result.stderr[-400:]))
        check(target.is_file(), (name, mode, 'missing ELF'))
        executed = invoke(target)
        check((executed.returncode, executed.stdout) == (expected % 256, stdout),
              (name, mode, 'runtime diverged', executed.returncode, executed.stdout, expected, stdout))
    a, b = baseline.read_bytes(), out.read_bytes()
    if len(b) < len(a):
        IMPROVEMENTS += 1
    check(len(b) <= len(a), (name, 'optimized output grew', len(a), len(b)))


def load_test(relative):
    path = ROOT / relative
    spec = importlib.util.spec_from_file_location('r277_' + path.stem, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    module.CLI = CLI
    return module


def main():
    # Exercise all inherited successful fixtures, including paired captures,
    # nested joins, loops, f64 fields and observable I/O.
    for relative, function, sig in (
        ('tests/r275/test_retained_straightline.py', 'case', 'straight'),
        ('tests/r276/test_retained_dag.py', 'case', 'dag'),
        ('tests/r276/test_native_loop_ssa.py', 'success', 'cyclic'),
    ):
        module = load_test(relative)
        old = getattr(module, function)
        def wrapped(d, name, src, want, stdout=b'', previous=old, group=sig):
            previous(d, name, src, want, stdout)
            compare(d, group + '_' + name, src, want, stdout)
        setattr(module, function, wrapped)
        module.main()

    rng = random.Random(277)
    with tempfile.TemporaryDirectory(prefix='kru-r277-opt-') as td:
        folder = Path(td)
        hdr = 'struct P{x:i32,y:i32}\n'
        for i in range(80):
            n = rng.randrange(0, 24)
            seed = rng.randrange(0, 8)
            factor = rng.randrange(1, 8)
            extra = rng.randrange(1, 17)
            code = (hdr + f'fn f(n:i32)->P{{var x:i32={seed};for i in 0..n{{'
                    f'var dead:i32=(i+{extra})*(i+{factor});'
                    'x=x+i;}ret P{x:x,y:4};}\n'
                    f'fn main()->i32{{let p:=f({n});ret p.x+p.y;}}')
            compare(folder, f'dead_loop_{i}', code, seed + n*(n-1)//2 + 4)

        # Preserve potentially trapping integer arithmetic and externally
        # observable actions, even if their produced scalar value is unused.
        preserve = (hdr +
                    'fn f(n:i32)->P{var x:i32=5;for i in 0..n{putc(65);'
                    'var unused:i32=i+3;x=x+1;}ret P{x:x,y:4};}\n'
                    'fn main()->i32{let p:=f(3);ret p.x+p.y;}')
        compare(folder, 'effects', preserve, 12, b'AAA')
        # An unused result does NOT make a potentially trapping division
        # dead. The process must still exit with Kru's checked trap status.
        trap_src = (hdr +
                    'fn f(n:i32)->P{var unused:i32=4/n;ret P{x:3,y:4};}\n'
                    'fn main()->i32{let p:=f(0);ret p.x+p.y;}')
        source = folder/'trapping_dead.kru'
        source.write_text(trap_src)
        for mode in ('ssa-pair-native', 'ssa-dce-native'):
            path = folder/(mode+'.trap.elf')
            compiled = invoke(CLI, mode, source, path)
            check(compiled.returncode == 0, ('trap compile', mode, compiled.returncode))
            executed = invoke(path)
            check(executed.returncode == 101, ('trap preserved',mode,executed.returncode))
        bad = folder/'not_pair.kru'
        bad.write_text('fn main()->i32{ret 5;}')
        target = folder/'not_pair.elf'
        result = invoke(CLI, 'ssa-dce-native', bad, target)
        check(result.returncode > 0 and not target.exists(), ('no-pair rejected',result.returncode))
        check(result.returncode >= 0, ('no-pair compiler crash', result.returncode))
    check(IMPROVEMENTS > 0, 'No demonstrated ELF size reduction')
    print(f'R277 opt-in SSA->Machine emission: {CHECKS} checks passed; '
          f'{IMPROVEMENTS} fixtures emitted smaller ELF files')


if __name__ == '__main__':
    main()
