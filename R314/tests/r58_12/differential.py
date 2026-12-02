#!/usr/bin/env python3
"""Independent seeded layout/constant oracle, release development only.

Uses Python only to generate cases/check native ELF exit status. Kru itself
compiles using its R0/R2 pinned x86-64 stages and no Python dependency.
"""
import pathlib
import random
import subprocess
import sys
import tempfile

count = int(sys.argv[1]) if len(sys.argv) > 1 else 128
rng = random.Random(0x5812A11)
root = pathlib.Path(__file__).resolve().parents[2]
primitives = {
    'u8': (1, 1), 'i8': (1, 1), 'u16': (2, 2), 'i16': (2, 2),
    'u32': (4, 4), 'i32': (4, 4), 'u64': (8, 8), 'i64': (8, 8),
}

def round_up(n, alignment):
    return (n + alignment - 1) & -alignment

with tempfile.TemporaryDirectory(prefix='kru-r5812-differential-') as td:
    source = pathlib.Path(td, 'case.kru')
    elf = pathlib.Path(td, 'case.elf')
    for case in range(count):
        fields = []
        size = 0
        align = 1
        for field in range(rng.randrange(1, 11)):
            primitive = rng.choice(list(primitives))
            elem_size, elem_align = primitives[primitive]
            length = rng.randrange(0, 10)
            kind = rng.randrange(3)
            if kind == 0:
                typename, field_size = primitive, elem_size
            elif kind == 1:
                typename, field_size = f'[{primitive};{length}]', elem_size * length
            else:
                typename, field_size = f'[[{primitive};{length}];2]', elem_size * length * 2
            size = round_up(size, elem_align)
            fields.append((f'f{field}', typename, size))
            size += field_size
            align = max(align, elem_align)
        size = round_up(size, align)
        field_name, _, field_offset = rng.choice(fields)
        expected = (field_offset + size + align + case % 9) & 0xff
        rendered = ','.join(f'{name}:{typename}' for name, typename, _ in fields)
        program = (
            f'struct Shape{{{rendered}}}\n'
            f'const FIELD:u64 := comptime{{offset_of<Shape>({field_name})}}\n'
            f'const SIZE:u64 := comptime{{size_of<Shape>()}}\n'
            f'const ALIGN:u64 := comptime{{align_of<Shape>()}}\n'
            f'pub fn main()->i32{{ret cast<i32>(FIELD+SIZE+ALIGN)+{case%9}}}\n'
        )
        source.write_text(program)
        built = subprocess.run([str(root/'kru'), 'build', str(source), str(elf)], cwd=root, capture_output=True, text=True)
        if built.returncode:
            raise AssertionError(f'Case {case} rejected valid source: {built.stderr}\n{program}')
        ran = subprocess.run([str(elf)], cwd=root, capture_output=True, text=True)
        if ran.returncode != expected:
            raise AssertionError(f'Case {case} returned {ran.returncode}, expected {expected}\n{program}')
print(f'R58.12 independent differential PASS: {count} typed native layout-constant programs')
