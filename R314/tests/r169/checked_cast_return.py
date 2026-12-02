#!/usr/bin/env python3
"""Checked casts trap with both scalar and two-register return ABIs."""
from pathlib import Path
import subprocess
import tempfile


ROOT = Path(__file__).resolve().parents[2]
SOURCE = '''
struct Pair {first:i64,second:u64}
fn pair(x:u64)->Pair {
    let first := cast<i64>(x)
    let result := Pair{first:first,second:2u64}
    ret result
}
fn unused(x:u64)->Pair {
    let conversion := cast<i64>(x)
    let result := Pair{first:40i64,second:2u64}
    ret result
}
pub fn main()->i32 {
    let result := $fn($numberu64)
    assert_equal(result.first,40i64)
    assert_equal(result.second,2u64)
    ret 42
}
'''


def main():
    with tempfile.TemporaryDirectory(prefix='kru-cast-return-') as tmp:
        source = Path(tmp) / 'program.kru'
        out = source.with_suffix('.elf')
        for mode in ('build', 'fast-build'):
            for fn in ('pair', 'unused'):
                for number, expected in [(40, 42), (1 << 63, 101)]:
                    source.write_text(SOURCE.replace('$fn', fn).replace('$number', str(number)))
                    subprocess.run([ROOT/'kru', mode, source, out], check=True, timeout=10)
                    run = subprocess.run([out], capture_output=True, timeout=10)
                    assert run.returncode == expected, (mode, fn, number, run)
                    assert (b'kru:' in run.stderr) == (expected == 101), (mode, fn, run.stderr)
    print('Checked casts: eight pair return controls passed')


if __name__ == '__main__':
    main()
