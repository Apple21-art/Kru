#!/usr/bin/env python3
"""Development-only signed/unsigned SysV register-hole oracle.

The production compiler and linked program contain no Python/C dependency.
Full 64-bit values are asserted in Kru source, not truncated to exit codes.
"""
from pathlib import Path
import itertools
import os
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
KRU = ROOT / 'kru'
SAMPLES = {
    'i32': '-2147483647',
    'u32': '4294967295u32',
    'i64': '-9223372036854775807i64',
    'u64': '18446744073709551615u64',
}


def source(t1, t2, trailing, extra):
    v1, v2, vz = (SAMPLES[t] for t in (t1, t2, trailing))
    w_param = ',w:i64' if extra else ''
    w_arg = ',-9000000000000000001i64' if extra else ''
    w_assert = 'assert_equal(w,-9000000000000000001i64)' if extra else ''
    call_args = f'11i64,22i64,33i64,44i64,55i64,p,{vz}{w_arg}'
    param = f'a:i64,b:i64,c:i64,d:i64,e:i64,p:P,z:{trailing}{w_param}'
    return f'''struct P{{ x:{t1}, y:{t2} }}
fn left({param})->{t1}{{ ret p.x }}
fn right({param})->{t2}{{ ret p.y }}
fn tail({param})->{trailing}{{ ret z }}
pub fn main()->i32{{
 let p:=P{{ x:{v1}, y:{v2} }}
 assert_equal(left({call_args}),{v1})
 assert_equal(right({call_args}),{v2})
 assert_equal(tail({call_args}),{vz})
 ret 0
}}
'''



def main():
    total = 0
    with tempfile.TemporaryDirectory(prefix='kru-r126-') as directory:
        directory = Path(directory)
        for a, b, t, extra in itertools.product(SAMPLES, SAMPLES, SAMPLES, (False, True)):
            # A full 32/32 pair fits GPR 6: these tests also guard that old path.
            label = f'{a}_{b}_{t}_{int(extra)}'
            src = directory / f'{label}.kru'
            elf = directory / f'{label}.elf'
            src.write_text(source(a, b, t, extra))
            cp = subprocess.run([str(KRU), 'fast-build', str(src), str(elf)],
                                env={'PATH': '/nonexistent'}, capture_output=True, timeout=10)
            if cp.returncode != 0:
                raise AssertionError((label, 'compile', cp.stderr.decode()))
            result = subprocess.run([str(elf)], capture_output=True, timeout=10)
            if (result.returncode, result.stdout, result.stderr) != (0, b'', b''):
                raise AssertionError((label, 'execute', result.returncode, result.stdout, result.stderr))
            total += 1
    assert total == 128
    print(f'R126 ABI matrix PASS: {total}/128 signedness/width/trailing-register and stack combinations')


if __name__ == '__main__':
    main()
