#!/usr/bin/env python3
"""Developer-only seeded independent layout oracle; not a Kru build dependency."""
import random
import subprocess
import sys
import tempfile
from pathlib import Path

R = random.Random(0x5811)
root = Path(__file__).resolve().parents[2]
scalar = [("u8", 1, 1), ("i16", 2, 2), ("u32", 4, 4), ("i64", 8, 8),
          ("f32", 4, 4), ("f64", 8, 8), ("bool", 1, 1), ("f16", 2, 2),
          ("u128", 16, 16)]

def pad(n, a):
    return (n + a - 1) // a * a

def aggregate(fields):
    n, a = 0, 1
    for size, align in fields:
        n = pad(n, align) + size
        a = max(a, align)
    return pad(n, a), a

def fields_for_struct(max_count=7):
    result, layout = [], []
    for i in range(R.randrange(0, max_count + 1)):
        name, size, align = R.choice(scalar)
        if R.random() < 0.35:
            factor = R.randrange(0, 6)
            name, size = f"[{name}; {factor}]", size * factor
        result.append(f"f{i}: {name}")
        layout.append((size, align))
    return result, aggregate(layout)

cases = int(sys.argv[1]) if len(sys.argv) > 1 else 100
with tempfile.TemporaryDirectory(prefix="kru-r5811-oracle-") as td:
    t = Path(td)
    for i in range(cases):
        members, (base_size, base_align) = fields_for_struct()
        count = R.randrange(0, 5)
        arr_size = base_size * count
        tail_name, tail_size, tail_align = R.choice(scalar)
        extra, (wrapper_size, wrapper_align) = fields_for_struct(2)
        # A is by-value and declared first, verifying dependent named layouts.
        wrapper_layout = aggregate([(1, 1), (arr_size, base_align), (tail_size, tail_align)])
        wrapper_size, wrapper_align = wrapper_layout
        old = "struct A {" + ",".join(members) + "}"
        wrap = f"struct B {{ tag: u8, a: [A; {count}], tail: {tail_name} }}"
        expected_size = (wrapper_size + wrapper_align) & 0xff
        code = (old + "\n" + wrap + "\n" +
                f"pub fn main()->i32{{ret cast<i32>(comptime{{size_of<B>()+align_of<B>()}})}}\n")
        (t / 'program.kru').write_text(code)
        subprocess.run([str(root/'kru'), 'build', str(t/'program.kru'), str(t/'program.elf')],
                       cwd=root, check=True, capture_output=True, timeout=5)
        proc = subprocess.run([str(t/'program.elf')], check=False, capture_output=True, timeout=5)
        if proc.returncode != expected_size:
            raise AssertionError(f"case {i}: expected {expected_size}, actual {proc.returncode}\n{code}")
print(f"R58.11 layout differential PASS: {cases} seeded source-to-ELF programs")
