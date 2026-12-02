#!/usr/bin/env python3
"""R278 offline differential tests for strictly forward-only read-after-def DCE.

The production pass is 100% x86-64 assembly. This test exercises paired
returns, CFG joins, early reads, effect roots, retained later uses, nested
calls, and conservative handling of backedges. It is not compiler code.
"""
from pathlib import Path
import random
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
CLI = ROOT / '.kru-current' / 'kru'
CHECKS = 0
NEW_SAVINGS = 0


def require(cond, message):
    global CHECKS
    CHECKS += 1
    if not cond:
        raise AssertionError(message)


def run(*args):
    return subprocess.run([str(a) for a in args], cwd=ROOT, capture_output=True, timeout=15)


def sample(folder, name, source, expected, stdout=b'', expect_new_saving=False):
    global NEW_SAVINGS
    path = folder / (name + '.kru')
    path.write_text(source)
    sizes = {}
    for mode in ('ssa-pair-native', 'ssa-dce-native'):
        out = folder / (name + '.' + mode + '.elf')
        result = run(CLI, mode, path, out)
        require(result.returncode == 0 and out.exists(),
                (name, mode, 'compile failed', result.returncode, result.stderr[-240:]))
        executed = run(out)
        require((executed.returncode, executed.stdout) == (expected % 256, stdout),
                (name, mode, 'runtime mismatch', executed.returncode, executed.stdout, expected))
        sizes[mode] = out.stat().st_size
    require(sizes['ssa-dce-native'] <= sizes['ssa-pair-native'],
            (name, 'ELF grew', sizes))
    if expect_new_saving:
        require(sizes['ssa-dce-native'] < sizes['ssa-pair-native'],
                (name, 'expected provably dead suffix not removed', sizes))
        NEW_SAVINGS += 1


def main():
    global CHECKS
    rng = random.Random(278)
    with tempfile.TemporaryDirectory(prefix='kru-r278-forward-') as td:
        d = Path(td)
        header = 'struct P{x:i32,y:i32}\n'
        for i in range(120):
            n = rng.randrange(-9, 23)
            op = i % 6
            pre = 'var x:i32=n+1;var y:i32=x+1;'
            if op == 0:
                mod = 'x=x+3;'
            elif op == 1:
                mod = 'x=17;'
            elif op == 2:
                mod = 'if n<4{x=x+1;}else{x=x+2;}'
            elif op == 3:
                mod = 'if n<5{if n<2{x=x+3;}else{x=x+4;}}else{x=x+5;}'
            elif op == 4:
                mod = 'putc(65);x=x+3;'
            else:
                # Positive case: later uses of x are required; a dead suffix
                # may not be fabricated merely because x was read earlier.
                mod = 'x=x+3;y=x+1;'
            std = b'A' if op == 4 else b''
            expected = (n + 9) if op != 5 else (n + 12)
            code = (header + f'fn f(n:i32)->P{{{pre}{mod}ret P{{x:y,y:7}};}}\n'
                    f'fn main()->i32{{let p:=f({n});ret p.x+p.y;}}')
            sample(d, f'forward_{i}', code, expected, std, expect_new_saving=op in (0, 1, 2, 3, 4))
        # Backedge: this program exercises the old whole-function gate. A
        # loop body may transfer execution to a lower record number, so a
        # read at an earlier ordinal can observe a later loop-carried def.
        for n in (0, 1, 2, 3, 9):
            code = (header + 'fn f(n:i32)->P{var x:i32=n+1;var y:i32=x+1;'
                    'for i in 0..n{x=x+3;}ret P{x:y,y:7};}\n'
                    f'fn main()->i32{{let p:=f({n});ret p.x+p.y;}}')
            sample(d, f'backedge_{n}', code, n+9)
        # A later assignment is not dead when the output needs the result.
        for n in (-3, 0, 4, 13):
            code = (header + 'fn f(n:i32)->P{var x:i32=n+1;var y:i32=x+1;'
                    'if n<4{x=x+3;}else{x=x+5;}ret P{x:x,y:y};}\n'
                    f'fn main()->i32{{let p:=f({n});ret p.x+p.y;}}')
            expected = 2*n+3 + (3 if n < 4 else 5)
            sample(d, f'live_join_{n}', code, expected)
        # The opt-in verifier must still fail closed on a source program
        # that lacks a paired result; never leave an output executable.
        bad = d / 'scalar.kru'
        bad.write_text('fn main()->i32{ret 42;}')
        out = d / 'scalar.elf'
        p = run(CLI, 'ssa-dce-native', bad, out)
        require(p.returncode > 0 and not out.exists(),
                ('scalar source must reject', p.returncode, out.exists()))
    require(NEW_SAVINGS >= 90, ('too few guaranteed forward-only reductions', NEW_SAVINGS))
    print(f'R278 forward-only SSA DCE: {CHECKS} checks passed; '
          f'{NEW_SAVINGS} proved forward-only sources have smaller ELFs')


if __name__ == '__main__':
    main()
