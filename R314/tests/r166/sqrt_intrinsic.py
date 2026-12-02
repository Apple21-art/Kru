#!/usr/bin/env python3
"""Exercise typed f64_sqrt_bits, native paths, and raw MXCSR effects."""

import argparse
from contextlib import contextmanager, ExitStack
import ctypes as C
import hashlib
import itertools
import json
import mmap
from pathlib import Path
import random
import struct
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
FIXTURES = Path(__file__).resolve().parent
OP = 61
SQRTSD = bytes.fromhex('f2 0f 51 c0')
U64 = C.c_uint64
U32 = C.c_uint32
BAD_SOURCE = [
    'pub fn main()->i32{let x:=f64_sqrt_bits(1i32);ret 0}',
    'pub fn main()->i32{let x:=f64_sqrt_bits(1i64);ret 0}',
    'pub fn main()->i32{let x:=f64_sqrt_bits(1u32);ret 0}',
    'pub fn main()->i32{let x:=f64_sqrt_bits();ret 0}',
    'pub fn main()->i32{let x:=f64_sqrt_bits(1u64,2u64);ret 0}',
    'pub fn main()->i32{let x:i32:=f64_sqrt_bits(1u64);ret 0}',
    'pub fn main()->i32{let f64_sqrt_bits:=1u64;ret 0}',
    'fn f64_sqrt_bits(x:u64)->u64{ret x} pub fn main()->i32{ret 0}',
]


def run(args, data=None):
    return subprocess.run(args, input=data, capture_output=True, timeout=15)


def checked(args, data=None):
    proc = run(args, data)
    assert proc.returncode == 0, (args, proc.returncode, proc.stderr)
    return proc.stdout


def reject(args, data, label):
    proc = run(args, data)
    assert proc.returncode > 0 and not proc.stdout, (label, proc.returncode, proc.stderr)


def replace(blob, index, data):
    return blob[:index] + data + blob[index + len(data):]


def sqrt_record(wire):
    functions, records = struct.unpack_from('<II', wire, 8)
    base = 16 + functions * 8
    (index,) = [i for i in range(records) if wire[base + i * 8] == OP]
    for owner in range(functions):
        start, count = struct.unpack_from('<HH', wire, 16 + owner * 8)
        if start <= index < start + count:
            return base + index * 8, owner, base + records * 8, functions
    raise AssertionError('square-root record has no owner')


def check_wire_rejection(source, ssa, machine):
    for text in BAD_SOURCE:
        reject(source, text.encode(), text)
    probe = b'fn root(x:u64,y:u64)->u64{ret f64_sqrt_bits(x)} pub fn main()->i32{ret 0}'
    hir = checked(source, probe)
    assert hir.startswith(b'KRHIR059')
    canonical_ssa = checked(ssa, hir)
    assert canonical_ssa.startswith(b'KRSSA059')
    wire = checked(ssa, canonical_ssa)
    assert wire.startswith(b'KRMACH62')
    rejections = len(BAD_SOURCE)
    for packet, tool in [(hir, ssa), (wire, machine)]:
        loc, owner, trailer, functions = sqrt_record(packet)
        op, dst, src, duplicate, imm = struct.unpack_from('<BBBBI', packet, loc)
        assert (op, src, duplicate, imm) == (OP, 0, 0, 0)
        is_hir = packet is hir
        if is_hir:
            assert packet[trailer:trailer + 8] == b'KRHTYP59'
            tags = trailer + 16 + functions + owner * 256
        else:
            assert packet[trailer:trailer + 8] == b'KRMTYP62'
            tags = trailer + 16 + 17 + owner * 273
        assert [packet[tags + reg] for reg in (dst, src, 1)] == [3, 3, 3]
        variants = [
            (replace(packet, loc + 3, b'\x01'), 'distinct, defined u64 source'),
            (replace(packet, loc + 4, b'\x01'), 'nonzero reserved immediate'),
            (replace(replace(packet, loc + 2, b'\xfd\xfd'), tags + 253, b'\x03'),
             'undefined duplicated u64 source'),
        ]
        for reg, tag in itertools.product((src, dst), (0, 1, 2, 4)):
            variants.append((replace(packet, tags + reg, bytes([tag])), ('tag', reg, tag)))
        legacy = b'KRHIR037' if is_hir else b'KRMACH31'
        variants.append((replace(packet[:trailer], 0, legacy), 'untyped packet'))
        if not is_hir:
            legacy_typed = replace(packet[:-functions], 0, b'KRMACH60')
            variants.append((replace(legacy_typed, trailer, b'KRMTYP60'), 'older typed Machine packet'))
        for malformed, label in variants:
            reject(tool, malformed, label)
        rejections += len(variants)
    loc, _, _, functions = sqrt_record(hir)
    index = (loc - 16 - functions * 8) // 8
    ssa_opcode = 32 + len(hir) + index * 96 + 4
    assert canonical_ssa[ssa_opcode] == OP
    reject(ssa, replace(canonical_ssa, ssa_opcode, b'\x2f'), 'forged canonical SSA opcode')
    return rejections + 1


def check_pipeline(stages, source, ssa, machine, work):
    text = (FIXTURES / 'sqrt_bits.kru').read_bytes()
    padded = text + b'\n'.join(f'fn pad{i}()->i32{{ret 0}}'.encode() for i in range(64))
    sizes = {}
    for label, program, signatures in [
        ('scalar', text, (b'KRHIR059', b'KRSSA059', b'KRMACH62', b'KRFN0150')),
        ('function-local', padded, (b'KRHIR161', b'KRFN0161', b'KRMAC161', b'KRFN0161')),
    ]:
        hir = checked(source, program)
        ir = checked(ssa, hir)
        wire = checked(ssa, ir)
        fnir = checked([*ssa, '--function-ir'], hir)
        assert (hir[:8], ir[:8], wire[:8], fnir[:8]) == signatures
        assert checked(ssa, fnir) == wire
        direct = checked(machine, wire)
        fused = checked([stages / 'kru-fused74.elf'], program)
        obj = checked([stages / 'kru-elf-object34.elf'], direct)
        link_input = b'KRULNK35' + struct.pack('<III', 1, 0, len(obj)) + obj
        linked = checked([stages / 'kru-elf-link37.elf'], link_input)
        assert fused == direct and SQRTSD in obj
        for kind, image in [('direct', direct), ('fused', fused), ('linked', linked)]:
            assert image.count(SQRTSD) == 1, (label, kind)
            path = work / f'{label}-{kind}.elf'
            path.write_bytes(image)
            path.chmod(0o755)
            checked([path])
        sizes[label] = {'direct': len(direct), 'object': len(obj), 'linked': len(linked)}
    return sizes


def check_cli(kru, work):
    source = FIXTURES / 'sqrt_bits.kru'
    direct = work / 'cli-direct.elf'
    built = work / 'cli-build.elf'
    obj = work / 'cli-object.o'
    linked = work / 'cli-linked.elf'
    fnir = work / 'cli-program.fnir'
    replayed = work / 'cli-replayed.elf'
    checked([kru, 'check', source])
    checked([kru, 'fast-build', source, direct])
    checked([kru, 'build', source, built])
    checked([kru, 'object', source, obj])
    checked([kru, 'link', linked, obj])
    checked([kru, 'typed-fnir', source, fnir])
    checked([kru, 'fnir-build', fnir, replayed])
    for path in (direct, built, linked, replayed):
        assert SQRTSD in path.read_bytes()
        checked([path])
    assert built.read_bytes() == linked.read_bytes()
    bad = work / 'cli-invalid.kru'
    for text in BAD_SOURCE:
        bad.write_text(text)
        for command in ('fast-build', 'build'):
            direct.write_bytes(b'previous output')
            proc = run([kru, command, bad, direct])
            assert proc.returncode > 0 and not proc.stdout and direct.read_bytes() == b'previous output'
    return {'commands': ['check', 'fast-build', 'build', 'object', 'link', 'typed-fnir', 'fnir-build'],
            'failed_builds_preserving_output': len(BAD_SOURCE) * 2}


@contextmanager
def native_body(image):
    with mmap.mmap(-1, len(image), prot=mmap.PROT_READ | mmap.PROT_WRITE) as mem:
        mem.write(image)
        base = C.addressof(C.c_char.from_buffer(mem))
        protect = C.CDLL(None).mprotect
        protect.argtypes = [C.c_void_p, C.c_size_t, C.c_int]
        assert protect(base, len(image), mmap.PROT_READ | mmap.PROT_EXEC) == 0
        (entry,) = struct.unpack_from('<Q', image, 24)
        assert image[entry + 4] == 0xe8
        (displacement,) = struct.unpack_from('<i', image, entry + 5)
        yield base + entry + 9 + displacement


def check_mxcsr(stages, source, ssa, machine, work):
    probe = b'pub fn main(x:u64)->u64{ret f64_sqrt_bits(x)}'
    dead_probe = b'pub fn main(x:u64)->u64{let ignored:=f64_sqrt_bits(x);ret 0u64}'
    images = {}
    for variant, text in [('used', probe), ('dead', dead_probe)]:
        hir = checked(source, text)
        image = checked(machine, checked(ssa, checked(ssa, hir)))
        fused = checked([stages / 'kru-fused74.elf'], text)
        assert fused.count(SQRTSD) == image.count(SQRTSD) == 1
        images[variant] = image
        if fused != image:
            images[f'fused-{variant}'] = fused
    # Direct Machine case checks the legal mutable dst == src form independently.
    hir = checked(source, probe)
    packet = checked(ssa, checked(ssa, hir))
    loc, _, _, _ = sqrt_record(packet)
    op, dst, src, _, _ = struct.unpack_from('<BBBBI', packet, loc)
    assert op == OP and packet[loc + 8:loc + 10] == bytes([6, dst])
    alias = replace(replace(packet, loc + 1, bytes([src])), loc + 9, bytes([src]))
    images['alias'] = checked(machine, alias)

    obj, shared = work / 'mxcsr.o', work / 'mxcsr.so'
    checked(['as', '--64', '-o', obj, FIXTURES / 'sqrt_mxcsr.S'])
    checked(['ld', '-shared', '-z', 'noexecstack', '-o', shared, obj])
    oracle = C.CDLL(str(shared))
    oracle.mxcsr_mask.restype = U32
    oracle.reference.argtypes = [U64, U32, C.POINTER(U64)]
    oracle.reference.restype = U32
    oracle.invoke.argtypes = [C.c_void_p, U64, U32, C.POINTER(U64)]
    oracle.invoke.restype = U32
    mask = oracle.mxcsr_mask() or 0xffbf
    modes = sorted({(0x1f80 | (rc << 13) | ftz | daz | flags) & mask
                    for rc, ftz, daz, flags in itertools.product(
                        range(4), (0, 0x8000), (0, 0x40), (0, 0x15))})
    inputs = [0, 1 << 63, 1, (1 << 52) - 1, 1 << 52, (1 << 63) + 1,
              0x3ff0000000000000, 0x4000000000000000, 0x4010000000000000,
              0x7fefffffffffffff, 0x7ff0000000000000, 0xfff0000000000000,
              0x7ff8000000000042, 0xfff8000000000042, 0x7ff0000000000042,
              0xfff0000000000042, 0xbff0000000000000]
    rng = random.Random(166)
    inputs.extend(rng.getrandbits(64) for _ in range(128))
    result, expected = U64(), U64()
    with ExitStack() as stack:
        functions = {name: stack.enter_context(native_body(image)) for name, image in images.items()}
        for bits, mode in itertools.product(inputs, modes):
            expected_flags = oracle.reference(bits, mode, C.byref(expected))
            for name, address in functions.items():
                flags = oracle.invoke(address, bits, mode, C.byref(result))
                value = 0 if name.endswith('dead') else expected.value
                assert (result.value, flags) == (value, expected_flags), (name, hex(bits), hex(mode))
    return {'shapes': list(images), 'inputs': len(inputs), 'modes': len(modes),
            'complete_comparisons': len(inputs) * len(modes) * len(images)}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--stages', type=Path, default=ROOT / 'compiler/prebuilt')
    parser.add_argument('--cli', type=Path, help='also qualify this installed native driver')
    parser.add_argument('--evidence', type=Path)
    args = parser.parse_args()
    stages = args.stages.resolve()
    source = [stages / 'kru-source37.elf', '--typed']
    ssa = [stages / 'kru-ssa37.elf']
    machine = [stages / 'kru-machine37.elf']
    with tempfile.TemporaryDirectory(prefix='kru-sqrt166-') as directory:
        work = Path(directory)
        report = {
            'status': 'PASS',
            'fail_closed_checks': check_wire_rejection(source, ssa, machine),
            'native_output_bytes': check_pipeline(stages, source, ssa, machine, work),
            'mxcsr': check_mxcsr(stages, source, ssa, machine, work),
            'image_sha256': {name: hashlib.sha256((stages / name).read_bytes()).hexdigest()
                             for name in ('kru-source37.elf', 'kru-ssa37.elf',
                                          'kru-machine37.elf', 'kru-fused74.elf')},
        }
        if args.cli:
            report['cli'] = check_cli(args.cli.resolve(), work)
    rendered = json.dumps(report, indent=2) + '\n'
    if args.evidence:
        args.evidence.parent.mkdir(parents=True, exist_ok=True)
        args.evidence.write_text(rendered)
    print(rendered, end='')


if __name__ == '__main__':
    main()
