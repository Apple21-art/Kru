#!/usr/bin/env python3
"""Development-only exhaustive 4x4 integer-field ABI matrix.

No Python, C, assembler, or host linker participates in native builds. This
harness only generates `.kru` fixtures, invokes the pinned Kru CLI with an
empty tool PATH, and runs the resulting freestanding ELF programs.
"""
from pathlib import Path
import itertools, os, subprocess, tempfile

ROOT = Path(__file__).resolve().parents[2]
KRU = ROOT / 'kru'
VALUES = {
    'i32': '-2147483647',
    'u32': '4294967295u32',
    'i64': '-9223372036854775807i64',
    'u64': '18446744073709551615u64',
}


def program(first, second, prefix):
    scalar_formals = ', '.join(f'z{i}: i64' for i in range(prefix))
    formal = scalar_formals + (', ' if prefix else '') + 'p: P'
    scalar_actuals = ', '.join(f'{i+1}i64' for i in range(prefix))
    actual = scalar_actuals + (', ' if prefix else '') + 'p'
    a, b = VALUES[first], VALUES[second]
    return f'''struct P {{ a: {first}, b: {second} }}
fn left({formal}) -> {first} {{ ret p.a }}
fn right({formal}) -> {second} {{ ret p.b }}
pub fn main() -> i32 {{
    let p := P {{ a: {a}, b: {b} }}
    assert_equal(left({actual}), {a})
    assert_equal(right({actual}), {b})
    ret 0
}}
'''


def main():
    count = 0
    with tempfile.TemporaryDirectory(prefix='kru-r125-matrix-') as td:
        td = Path(td)
        for a, b in itertools.product(VALUES, repeat=2):
            for prefix in (0, 4, 5, 6):
                stem = f'{a}_{b}_prefix{prefix}'
                src, elf = td / (stem + '.kru'), td / (stem + '.elf')
                src.write_text(program(a, b, prefix))
                result = subprocess.run([str(KRU), 'fast-build', str(src), str(elf)],
                         env={'PATH': '/nonexistent'}, capture_output=True, timeout=10)
                if result.returncode:
                    raise AssertionError((stem, 'compile', result.stderr.decode()))
                output = subprocess.run([str(elf)], capture_output=True, timeout=10)
                if output.returncode or output.stdout or output.stderr:
                    raise AssertionError((stem, 'execute', output.returncode, output.stdout, output.stderr))
                count += 1
    assert count == 64
    print(f'R125 ABI matrix PASS: {count}/64 complete signed/unsigned and 32/64-bit argument layouts, four SysV register/stack placements')


if __name__ == '__main__':
    main()
