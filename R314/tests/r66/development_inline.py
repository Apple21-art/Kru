#!/usr/bin/env python3
"""Development-only full-width differential oracle for R66 pure-leaf inlining.

Uses the production Kru frontend, SSA stage and machine emitter; Python
independently checks arithmetic semantics. Not a production dependency.
"""
from pathlib import Path
import ctypes as C
import mmap
import random
import struct
import subprocess

ROOT = Path(__file__).resolve().parents[2]
FRONT = ROOT / 'build/bootstrap/kru-source37.elf'
SSA = ROOT / 'build/bootstrap/kru-ssa37.elf'
MACHINE = ROOT / 'build/bootstrap/kru-machine37.elf'
TYPES = {'u32': (32, False, C.c_uint32), 'i32': (32, True, C.c_int32),
         'u64': (64, False, C.c_uint64), 'i64': (64, True, C.c_int64)}
RNG = random.Random(660066)

def checked_run(exe, data):
    result = subprocess.run([str(exe)], input=data, capture_output=True)
    if result.returncode:
        raise AssertionError(f'{exe}: exit {result.returncode}: {result.stderr[:250]!r}')
    return result.stdout

def wrap(n, width, signed):
    n &= (1 << width) - 1
    if signed and n >= (1 << (width - 1)):
        n -= (1 << width)
    return n

def make_native(source, ret_cty):
    hir = subprocess.run(
        [str(FRONT), '--typed'], input=source, capture_output=True, check=True).stdout
    ssa = checked_run(SSA, hir)
    mach = checked_run(SSA, ssa)
    assert mach[:8] == b'KRMACH60', mach[:8]
    nfn, nins = struct.unpack_from('<II', mach, 8)
    opcodes = [mach[16 + nfn * 8 + 8 * i] for i in range(nins)]
    native = checked_run(MACHINE, mach)
    entry = 0x209 + struct.unpack_from('<i', native, 0x205)[0]
    memory = mmap.mmap(-1, len(native), prot=mmap.PROT_READ | mmap.PROT_WRITE | mmap.PROT_EXEC)
    memory.write(native)
    fn = C.CFUNCTYPE(ret_cty, ret_cty)(C.addressof(C.c_char.from_buffer(memory)) + entry)
    return memory, fn, opcodes, native

subprocess.run([str(ROOT/'kru'), 'native-bootstrap'], cwd=ROOT, check=True,
               stdout=subprocess.DEVNULL)
programs = calls = eliminated = 0
for typename, (width, signed, cty) in TYPES.items():
    for op in ('+', '-', '*'):
        for variant in ('direct', 'local', 'left', 'right'):
            if variant == 'direct': body = f'ret a {op} b'
            elif variant == 'local': body = f'let v := a {op} b; ret v'
            elif variant == 'left': body = f'ret a {op} a'
            else: body = f'ret b {op} b'
            src = (f'fn leaf(a:{typename},b:{typename})->{typename} {{ {body} }}\n'
                   f'pub fn main(a:{typename})->{typename} {{ '
                   f'let x := leaf(a,3{typename}); ret x + 1{typename} }}\n').encode()
            memory, fn, opc, image = make_native(src, cty)
            # These small pure arithmetic callees must be inlined, not simply executed correctly.
            if variant != 'local' and 5 in opc:
                raise AssertionError(f'call remained: {typename} {op} {variant}')
            eliminated += int(5 not in opc)
            boundary = [0, 1, 2, 3, (1 << width) - 1, 1 << (width - 1)]
            values = [(RNG.getrandbits(width), 3) for _ in range(122)]
            values += [(boundary[i % len(boundary)], 3) for i in range(6)]
            for raw_a, raw_b in values:
                a, b = wrap(raw_a, width, signed), wrap(raw_b, width, signed)
                if variant == 'left': x, y = a, a
                elif variant == 'right': x, y = b, b
                else: x, y = a, b
                if op == '+': want = x + y + 1
                elif op == '-': want = x - y + 1
                else: want = x * y + 1
                expected = wrap(want, width, signed)
                got = fn(a)
                if got != expected:
                    raise AssertionError(f'{typename} {op} {variant}: {a=} {b=} {expected=} {got=}')
                calls += 1
            del fn
            memory.close()
            programs += 1
    for variant, body, operand in (
        ('identity', 'ret a', 'a'),
        ('copy', 'let t:=a; ret t', 'a'),
        ('constant', f'ret 17{typename}', 'constant'),
    ):
        src = (f'fn leaf(a:{typename},b:{typename})->{typename} {{ {body} }}\n'
               f'pub fn main(a:{typename})->{typename} {{ '
               f'let x := leaf(a,3{typename}); ret x + 1{typename} }}\n').encode()
        mem, fn, opc, _ = make_native(src, cty)
        if variant != 'copy' and 5 in opc: raise AssertionError(f'pure {variant} call remained: {typename}')
        eliminated += int(5 not in opc)
        for _ in range(128):
            a,b = wrap(RNG.getrandbits(width),width,signed),wrap(RNG.getrandbits(width),width,signed)
            expected=wrap((17 if operand == 'constant' else a) + 1,width,signed)
            got = fn(a)
            if got != expected: raise AssertionError((typename, variant,a,b,got,expected))
            calls += 1
        del fn;mem.close();programs += 1
print(f'R66 full-width independent oracle PASS: {programs} compiled programs, {calls} calls, {eliminated} statically eliminated call sites, all four integer widths')
