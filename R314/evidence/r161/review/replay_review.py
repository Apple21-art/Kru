#!/usr/bin/env python3
"""Independent R161 review replay; development qualification only.

Run from any directory:
  PYTHONDONTWRITEBYTECODE=1 python3 evidence/r161/review/replay_review.py \
      --report /tmp/r161-independent-review.json

Reads implementation files and released images. All generated assembly,
executables and source fixtures live in a temporary directory under /tmp.
Only the explicitly requested report path is written outside that directory.
"""
import argparse
import hashlib
import importlib.util
import json
import os
from pathlib import Path
import random
import struct
import subprocess
import sys
import tempfile

sys.dont_write_bytecode = True
ROOT = Path(__file__).resolve().parents[3]
LEDGERS = [
    'compiler/frontend/source37.S', 'compiler/ssa/ssa37.S',
    'compiler/ssa/function161.S', 'compiler/machine/machine37.S',
    'compiler/object/elf-object34.S', 'compiler/link/elf-link37.S',
    'compiler/fused/driver.S', 'compiler/native_driver/driver75.S',
    'tools/modules/resolve.sh', 'tools/cli/pipeline.sh',
    'tools/cli/kru-legacy.sh', 'tools/development/freeze161.py',
    'tests/r161/run.sh', 'tests/r161/cli_capacity.py',
]
IMAGES = [f'compiler/prebuilt/kru-{name}.elf' for name in (
    'source37', 'ssa37', 'machine37', 'elf-object34', 'elf-link37', 'fused74')]


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def run(argv, data=None):
    return subprocess.run([str(x) for x in argv], input=data,
                          capture_output=True, timeout=90, cwd=ROOT,
                          env=dict(os.environ, PYTHONDONTWRITEBYTECODE='1'))


def good(argv, data=None):
    result = run(argv, data)
    assert result.returncode == 0, (list(map(str, argv)), result.returncode, result.stderr)
    assert not result.stderr, result.stderr
    return result.stdout


def rec(op, dst=0, a=0, b=0, imm=0):
    return struct.pack('<BBBBI', op, dst, a, b, imm & 0xffffffff)


def hir161(bodies, argcs, maps):
    f, n = len(bodies), sum(map(len, bodies))
    packet = bytearray(b'KRHIR161' + struct.pack('<II', f, n))
    first = 0
    for body, argc in zip(bodies, argcs):
        packet += struct.pack('<HHI', first, len(body), argc)
        first += len(body)
    first = 0
    for body in bodies:
        for instruction in body:
            if instruction[0] in (7, 8):
                target = struct.unpack_from('<I', instruction, 4)[0] + first
                instruction = instruction[:4] + struct.pack('<I', target)
            packet += instruction
        first += len(body)
    packet += b'KRHTYP62' + struct.pack('<II', f, n)
    packet += bytes([1] * f) + b''.join(maps) + bytes(f)
    return bytes(packet)


def mutation_parity(ssa):
    loop = [rec(1, 1), rec(11, 2, 1), rec(11, 3, 1), rec(1, 4, imm=1),
            rec(12, 5, 3, 0), rec(8, a=5, imm=10), rec(15, 2, 2, 3),
            rec(15, 3, 3, 4), rec(7, imm=4), rec(1, 1, imm=99), rec(6, 2)]
    raw = hir161([[rec(1, imm=42), rec(6)], loop], [0, 1],
                 [bytes([1] * 6 + [0] * 250)] * 2)
    rng = random.Random(20261108)
    accepted = rejected = 0
    for i in range(2000):
        changed = bytearray(raw)
        for _ in range(1 if i < 1000 else rng.randrange(1, 5)):
            offset = rng.randrange(8, len(changed))
            changed[offset] ^= 1 << rng.randrange(8)
        new = run([ssa], changed)
        changed[:8] = b'KRHIR062'
        legacy = run([ssa], changed)
        assert new.returncode in (0, 1), (i, new.returncode)
        assert new.returncode == legacy.returncode, (i, new.returncode, legacy.returncode)
        if new.returncode:
            assert not new.stdout and not legacy.stdout, ('partial publication', i)
            rejected += 1
        else:
            accepted += 1
    return dict(seed=20261108, packets=2000, native_invocations=4000,
                accepted_by_both=accepted, rejected_by_both=rejected,
                crashes=0, rejection_stdout_bytes=0)


def build_fused(tmp):
    for name, relative in (
        ('front', 'compiler/frontend/source37.S'),
        ('ssa', 'compiler/ssa/ssa37.S'),
        ('machine', 'compiler/machine/machine37.S'),
    ):
        text = (ROOT / relative).read_text()
        text = text.replace('.global _start', f'.global kru_{name}_start', 1)
        text = text.replace('_start:', f'kru_{name}_start:', 1)
        text = text.replace(' syscall\n', ' call kru_stage_syscall\n')
        if name == 'ssa':
            text = '.set KRU_FUSED_ONEPASS,1\n' + text
            text = text.replace('.section .bss\n',
                '.section .bss.kru_ssa,"aw",@nobits\n.balign 4096\n'
                '.global kru_ssa_reset_begin\nkru_ssa_reset_begin:\n', 1)
            text += ('\n.section .bss.kru_ssa,"aw",@nobits\n.balign 4096\n'
                     '.global kru_ssa_reset_end\nkru_ssa_reset_end:\n')
        source = tmp / (name + '.S')
        source.write_text(text)
        good(['as', '--64', '-I', ROOT, '-o', tmp / (name + '.o'), source])
    good(['as', '--64', '-o', tmp / 'driver.o', ROOT / 'compiler/fused/driver.S'])
    output = tmp / 'review-fused'
    good(['ld', '-z', 'noexecstack', '-o', output,
          *[tmp / (name + '.o') for name in ('driver', 'front', 'ssa', 'machine')]])
    return output


def execute(tmp, name, image, expected=0):
    path = tmp / (name + '.elf')
    path.write_bytes(image)
    path.chmod(0o700)
    result = run([path])
    assert result.returncode == expected, (name, result.returncode, result.stderr)
    assert not result.stdout and not result.stderr, (name, result.stdout, result.stderr)


def pipeline(tmp, fused, source, name):
    data = source.encode()
    hir = good([ROOT / IMAGES[0], '--typed'], data)
    receipt = good([ROOT / IMAGES[1]], hir)
    machine = good([ROOT / IMAGES[1]], receipt)
    image = good([ROOT / IMAGES[2]], machine)
    rebuilt = good([fused], data)
    released = good([ROOT / IMAGES[5]], data)
    assert image == rebuilt == released, name
    execute(tmp, name, image)
    f, n = struct.unpack_from('<II', hir, 8)
    return dict(name=name, functions=f, hir_records=n,
                source_bytes=len(data), elf_bytes=len(image), elf_sha256=hashlib.sha256(image).hexdigest(),
                isolated_fused_standalone_released_byte_equality=True, executed_exit=0)


def source_fixtures(tmp, fused):
    filler = '\n'.join(f'fn filler{i}()->i32{{ret {i}}}' for i in range(253))
    types = ['i32', 'i64', 'u64', 'u32'] * 3
    args = ','.join(f'p{i}:{t}' for i, t in enumerate(types))
    values = ','.join(f'{i+1}{t}' for i, t in enumerate(types))
    checks = ''.join(f'assert_equal(p{i},{i+1}{t});' for i, t in enumerate(types))
    source = (f'fn target({args})->u64{{{checks}ret 42u64}}\n' + filler +
              f'\nfn helper()->i32{{assert_equal(target({values}),42u64);ret 0}}\n'
              'pub fn main()->i32{ret helper()}\n')
    rows = [pipeline(tmp, fused, source, 'main-last-12args-callee255')]
    filler = '\n'.join(f'fn filler{i}()->i32{{ret {i}}}' for i in range(251))
    source = ('struct P{x:i32,y:u64}\n'
              'fn make(x:i32,y:u64)->P{let p:=P{x:x,y:y};ret p}\n'
              'fn forward(x:i32,y:u64)->P{ret make(x,y)}\n'
              'fn branched(k:i32)->P{if k==0{ret forward(-2147483647i32,18446744073709551615u64)}'
              'else{ret make(2147483647i32,9223372036854775808u64)}}\n' + filler +
              '\nfn helper()->i32{let p:=branched(0);assert_equal(p.x,-2147483647i32);'
              'assert_equal(p.y,18446744073709551615u64);let q:=branched(1);'
              'assert_equal(q.x,2147483647i32);assert_equal(q.y,9223372036854775808u64);ret 0}\n'
              'pub fn main()->i32{ret helper()}\n')
    rows.append(pipeline(tmp, fused, source, 'main-last-pair-callee255'))
    spec = importlib.util.spec_from_file_location('r161_review_source', ROOT / 'tests/r161/test_capacity.py')
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    path = tmp / 'math.kru'
    path.write_text(module.math_source())
    resolved = tmp / 'math.resolved.kru'
    good(['bash', '-c', 'root=$1; source "$root/tools/modules/resolve.sh"; kru_resolve_source "$2" "$3"',
          '_', ROOT, path, resolved])
    rows.append(pipeline(tmp, fused, resolved.read_text(), 'math-all67'))
    return rows


def simultaneous_wire_boundary(tmp, ssa):
    bodies = [[rec(7, imm=i+1) for i in range(509)] + [rec(1, imm=42), rec(6)]] * 128
    bodies += [[rec(6)]] * 128
    bodies[0] = [rec(7, imm=i+1) for i in range(508)] + [rec(1, imm=42), rec(6)]
    hir = hir161(bodies, [0] * 128 + [1] * 128, [bytes([1] + [0] * 255)] * 256)
    assert struct.unpack_from('<II', hir, 8) == (256, 65535)
    receipt = good([ssa], hir)
    machine = good([ssa], receipt)
    image = good([ROOT / IMAGES[2]], machine)
    execute(tmp, 'combined-max-wire', image, expected=42)
    return dict(functions=256, hir_records=65535, machine_records=struct.unpack_from('<I', machine, 12)[0],
                hir_bytes=len(hir), receipt_bytes=len(receipt), machine_bytes=len(machine),
                elf_bytes=len(image), executed_exit=42)


def exact_source_boundary(tmp):
    loops = [123] * 131
    loops[-1] = 96
    def source():
        lines = [f'pub fn main()->i32{{assert_equal(f1(0u64),{len(loops)}u64);ret 0}}']
        for i, count in enumerate(loops, 1):
            lines += [f'fn f{i}(x:u64)->u64{{var y:=x', 'y=y+1u64',
                      *['loop { break }'] * count,
                      f'ret f{i+1}(y)' if i < len(loops) else 'ret y', '}']
        return ('\n'.join(lines) + '\n').encode()
    hir = good([ROOT / IMAGES[0], '--typed'], source())
    assert struct.unpack_from('<II', hir, 8) == (132, 65535)
    image = good([ROOT / IMAGES[5]], source())
    execute(tmp, 'source-max', image)
    loops[-1] += 1
    result = run([ROOT / IMAGES[5]], source())
    assert result.returncode != 0 and not result.stdout and b'65535' in result.stderr
    return dict(functions=132, accepted_hir_records=65535, executed_exit=0,
                overflow_hir_records=65539, overflow_rejected=True, overflow_stdout_bytes=0)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--report', type=Path)
    args = parser.parse_args()
    before = {path: sha(ROOT / path) for path in LEDGERS + IMAGES}
    with tempfile.TemporaryDirectory(prefix='kru-r161-independent-review-', dir='/tmp') as directory:
        tmp = Path(directory)
        fused = build_fused(tmp)
        result = dict(status='PASS', verdict='Ready', files_sha256=before,
                      mutation_parity=mutation_parity(ROOT / IMAGES[1]),
                      source_fixtures=source_fixtures(tmp, fused),
                      combined_wire_boundary=simultaneous_wire_boundary(tmp, ROOT / IMAGES[1]),
                      source_wire_boundary=exact_source_boundary(tmp))
    assert before == {path: sha(ROOT / path) for path in before}, 'Reviewed files changed during replay'
    assert '--released --report evidence/r161/backend_released.json' in (ROOT / 'tests/r161/run.sh').read_text()
    result['resolved_finding'] = dict(file='tests/r161/run.sh', line=10,
        issue='Unsupported --output silently skipped backend report publication',
        resolution='Changed to the supported --report option; parser and runner now agree')
    text = json.dumps(result, indent=2) + '\n'
    if args.report:
        args.report.write_text(text)
    print(text, end='')


if __name__ == '__main__':
    main()
