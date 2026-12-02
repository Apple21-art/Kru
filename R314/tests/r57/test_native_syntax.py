#!/usr/bin/env python3
"""R57: developer-only full-width source→HIR→SSA→Machine→ELF oracle.
No Python, GCC, assembler or linker is used by normal Kru compilation.
"""
import hashlib
import os
import pathlib
import random
import subprocess
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[2]
KRU = ROOT / 'kru'
RNG = random.Random(570057)
INT_MIN = -(1 << 31)
MASK = (1 << 32) - 1
counts = {'valid': 0, 'invalid': 0, 'trap': 0}


def i32(v):
    v &= MASK
    return v if v < (1 << 31) else v - (1 << 32)


def run(home, src, outcome=0, *, invalid=False):
    source = home / 'main.kru'
    result = home / 'program.elf'
    source.write_text(src, encoding='utf8')
    result.unlink(missing_ok=True)
    build = subprocess.run([str(KRU), 'build', str(source), str(result)],
                           capture_output=True, timeout=30)
    if invalid:
        assert build.returncode != 0 and not result.exists(), (src, build.stderr)
        counts['invalid'] += 1
        return
    assert build.returncode == 0 and result.exists(), (src, build.stderr.decode(errors='replace'))
    got = subprocess.run([str(result)], capture_output=True, timeout=15)
    assert got.returncode == outcome, (src, got.returncode, outcome, got.stderr)
    counts['trap' if outcome == 101 else 'valid'] += 1
    return hashlib.sha256(result.read_bytes()).hexdigest()


def calc(a, b, op):
    if op == '+=': return i32(a + b)
    if op == '-=': return i32(a - b)
    if op == '*=': return i32(a * b)
    if op == '/=':
        if b == 0 or (a == INT_MIN and b == -1): return None
        q = abs(a) // abs(b)
        return -(q) if (a < 0) != (b < 0) else q
    if op == '%=':
        if b == 0 or (a == INT_MIN and b == -1): return None
        q = calc(a, b, '/=')
        return a - q * b
    if op == '&=': return i32(a & b)
    if op == '^=': return i32(a ^ b)
    if op == '|=': return i32(a | b)
    if op == '<<=':
        if b < 0 or b >= 32: return None
        return i32(a << b)
    if op == '>>=':
        if b < 0 or b >= 32: return None
        return i32(a >> b)
    raise AssertionError(op)


with tempfile.TemporaryDirectory(prefix='kru-r57-') as td:
    home = pathlib.Path(td)
    # Decimal, hex, binary, octal and underscore literals, with i32 range edges.
    for literal, expected in [('0x2A',42),('0X', None),('0b101010',42),('0o52',42),
                              ('0x2_A',42),('0b10_1010',42),('0o5_2',42),
                              ('2_147_483_647',2147483647),('-0x80000000',INT_MIN),
                              ('0x7fff_ffff',2147483647),('0b0',0),('0o0',0)]:
        if expected is None:
            run(home, f'pub fn main()->i32{{ret {literal}}}', invalid=True)
        else:
            run(home, f'pub fn main()->i32{{let x := {literal}\nif x != {expected} {{ret 1}}\nret 0}}')
    for invalid in ['0x', '0b', '0o', '0x_F', '0b2', '0o8', '1__0', '123_',
                    '0x80000000', '-0x80000001', '2147483648', '0Xff']:
        run(home, f'pub fn main()->i32{{ret {invalid}}}', invalid=True)

    # Full-width result comparison runs inside the generated Kru executable.
    # This distinguishes values differing by 256, unlike process-exit-only tests.
    for op in ('+=', '-=', '*=', '/=', '%=', '&=', '^=', '|=', '<<=', '>>='):
        for i in range(24):
            a = RNG.randrange(-2**31, 2**31)
            b = (RNG.randrange(-40, 41) if op in ('<<=', '>>=')
                 else RNG.randrange(-2**31, 2**31))
            if i == 0: a, b = INT_MIN, -1
            if i == 1: a, b = 2147483647, 1
            expected = calc(a, b, op)
            code = f'''pub fn main() -> i32 {{
var x := {a}
var delta := {b}
x {op} delta
'''
            if expected is None:
                run(home, code + 'ret 0\n}', outcome=101)
            else:
                run(home, code + f'if x != {expected} {{ret 1}}\nret 0\n}}')

    # Semicolon-free and explicit-terminator forms have identical semantics.
    text = '''fn scale(v: i32) -> i32 {ret v * 3}
pub fn main() -> i32 {
var result := 2
loop {
  result += 2
  if result == 4 { continue }
  if result == 10 { break }
}
ret scale(result)
}'''
    run(home, text, outcome=30)
    with_semis = text.replace('var result := 2\n', 'var result := 2;\n').replace('result += 2\n', 'result += 2;\n')
    with_semis = with_semis.replace('ret scale(result)\n','ret scale(result);\n')
    h1 = run(home, with_semis, outcome=30)
    h2 = run(home, with_semis, outcome=30)
    assert h1 == h2, 'nondeterministic ELF output'
    for x in (-5, 0, 4, 5, 9, 10, 11, 200):
        expected = 1 if x < 0 else 2 if x < 5 else 3 if x <= 10 else 4
        src = '''fn category(x:i32)->i32 {
if x < 0 {ret 1}
else if x < 5 {ret 2}
else if x <= 10 {ret 3}
else {ret 4}
}
''' + f'pub fn main()->i32{{ret category({x})}}'
        run(home, src, outcome=expected)
    # Include braced scopes and nested loops with different break targets.
    run(home, '''pub fn main()->i32 {
var x:=0
var y:=0
loop {
  x += 1
  loop {
    y += 1
    if y == 3 {break}
  }
  if x == 2 {break}
}
ret x + y
}''', outcome=5)
    # Ordinary statements cannot run together without punctuation/newline.
    for bad in [
        'pub fn main()->i32 { var x:=1 ret x }',
        'pub fn main()->i32 { var x:=1 x+=1; ret x }',
        'pub fn main()->i32 { let x:=1\nx+=1\nret x }',
        'pub fn main()->i32 { var x:=0; x++ ; ret x }',
        'pub fn main()->i32 { loop {break 3} ret 0 }',
        'pub fn main()->i32 { if 1 {ret 1} else if 2 {ret 2} }',
        'pub fn main()->i32 { var x:=0; x << = 2; ret x }',
    ]:
        run(home, bad, invalid=True)
    # A semicolon-free trailing comment does not swallow the next statement.
    run(home, 'pub fn main()->i32 {\nvar x:=40 // start\nx+=2 // update\nret x\n}', outcome=42)
    # Old library facility must continue through the very same native pipeline.
    lib = home / 'libs/mymath/mod.kru'
    lib.parent.mkdir(parents=True)
    lib.write_text('fn cube(x:i32)->i32 {ret x*x*x}\n')
    run(home, 'use mymath as m;\npub fn main()->i32{ret m.cube(3)}', outcome=27)

print(f"R57 PASS: {counts['valid']} full-width/native cases, {counts['trap']} checked traps, {counts['invalid']} source rejections")
