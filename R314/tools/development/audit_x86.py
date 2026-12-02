#!/usr/bin/env python3
"""Independent instruction-boundary/byte-decoding audit for emitted Kru ELF64.

Development-only: uses GNU objdump and LLVM objdump. Production does not invoke
external disassemblers. This is an independent decoder consistency check, NOT a
proof that each encoded instruction has the intended meaning, CFG or ABI.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
import shutil
import struct
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
GNU = re.compile(r'^\s*([0-9a-f]+):\s+((?:[0-9a-f]{2}[ \t]+)*[0-9a-f]{2})\s+(\S.*)$', re.I)
LLVM = re.compile(r'^\s*([0-9a-f]+):\s+((?:[0-9a-f]{2}[ \t]+)*[0-9a-f]{2})\s+(\S.*)$', re.I)


def file_layout(path):
    data = path.read_bytes()
    if len(data) < 0x260 or data[:6] != b'\x7fELF\x02\x01' or struct.unpack_from('<H', data, 18)[0] != 62:
        raise ValueError('expected x86-64 little-endian ELF64')
    if struct.unpack_from('<Q', data, 24)[0] != 0x200:
        raise ValueError('unexpected Kru _start entry; cannot safely locate generated functions')
    if data[0x204] != 0xe8:
        raise ValueError('unexpected Kru startup call encoding')
    start = 0x209 + struct.unpack_from('<i', data, 0x205)[0]
    # The generator places a relative call from _start to the entry function,
    # possibly a 5-byte dispatch stub. Skip the startup's embedded panic data.
    if not (0x240 <= start < len(data)):
        raise ValueError('Kru main call target is outside the generated body')
    e_phoff, e_phentsize, e_phnum = (struct.unpack_from('<Q', data, 32)[0],
                                    struct.unpack_from('<H', data, 54)[0],
                                    struct.unpack_from('<H', data, 56)[0])
    headers = []
    for index in range(e_phnum):
        offset = e_phoff + e_phentsize * index
        if offset + 56 > len(data):
            raise ValueError('truncated program header')
        typ, flags, file_off, _vaddr, _paddr, filesz, _memsz, _align = struct.unpack_from('<IIQQQQQQ', data, offset)
        headers.append((typ, flags, file_off, file_off + filesz))
    if not any(typ == 1 and (flags & 1) and a <= start < b and b >= len(data) for typ, flags, a, b in headers):
        raise ValueError('generated code not fully within executable PT_LOAD')
    if any(typ == 1 and flags & 1 and flags & 2 for typ, flags, *_ in headers):
        raise ValueError('W+X PT_LOAD segment')
    return data, start


def decode(program, args, label, start):
    proc = subprocess.run([program, *args], text=True, stdout=subprocess.PIPE,
                          stderr=subprocess.PIPE, timeout=20, check=False)
    if proc.returncode:
        raise RuntimeError(f'{label} decoder failed: {proc.stderr.strip()}')
    lines = {}
    for line in proc.stdout.splitlines():
        match = (GNU if label == 'GNU' else LLVM).match(line)
        if not match:
            continue
        address = int(match.group(1), 16)
        if address < start:
            continue
        raw = bytes.fromhex(match.group(2))
        instruction = match.group(3)
        if len(raw) > 15:
            raise RuntimeError(f'{label} instruction >15 bytes at 0x{address:x}')
        if label == 'GNU' and instruction.startswith(('.byte', '(bad)')):
            raise RuntimeError(f'{label} unknown instruction at 0x{address:x}: {instruction}')
        if label == 'LLVM' and ('<unknown>' in instruction or 'invalid' in instruction.lower()):
            raise RuntimeError(f'{label} unknown instruction at 0x{address:x}: {instruction}')
        lines[address] = raw
    if not lines:
        raise RuntimeError(f'{label} decoder returned no instructions')
    return lines


def audit(path):
    data, start = file_layout(path)
    end = len(data)
    gnu = shutil.which('objdump')
    llvm = shutil.which('llvm-objdump')
    if not gnu or not llvm:
        raise RuntimeError('independent audit requires both GNU objdump and llvm-objdump')
    a = decode(gnu, ['--disassemble-zeroes', '-D', '-b', 'binary', '-m', 'i386:x86-64',
                     '--insn-width=16', f'--start-address={start}', str(path)], 'GNU', start)
    b = decode(llvm, ['--disassemble-zeroes', '-d', f'--start-address={start}',
                      '--triple=x86_64-pc-linux-gnu', str(path)], 'LLVM', start)
    for label, items in [('GNU', a), ('LLVM', b)]:
        cursor = start
        for address, raw in sorted(items.items()):
            if address != cursor:
                raise RuntimeError(f'{label}: decoding hole/overlap at 0x{cursor:x} vs 0x{address:x}')
            if data[address:address + len(raw)] != raw:
                raise RuntimeError(f'{label}: decoder bytes do not match file at 0x{address:x}')
            cursor = address + len(raw)
        if cursor != end:
            raise RuntimeError(f'{label}: ended at 0x{cursor:x}, expected 0x{end:x}')
    if a != b:
        for addr in sorted(set(a) | set(b)):
            if a.get(addr) != b.get(addr):
                raise RuntimeError(f'independent decoder disagreement at 0x{addr:x}: GNU={a.get(addr)!r} LLVM={b.get(addr)!r}')
    return {'file': str(path), 'sha256': hashlib.sha256(data).hexdigest(),
            'code_start': start, 'code_end': end, 'instructions': len(a),
            'code_bytes': end - start, 'decoders': ['GNU objdump', 'LLVM objdump'],
            'result': 'PASS'}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('elf', type=Path, nargs='+', help='Kru-emitted raw freestanding ELF(s)')
    parser.add_argument('--json', type=Path, help='write structured audit evidence')
    args = parser.parse_args()
    records = []
    for path in args.elf:
        try:
            result = audit(path)
        except Exception as error:
            print(f'FAIL {path}: {error}', file=sys.stderr)
            return 1
        print(f"PASS {path}: {result['instructions']} independent instruction boundaries, {result['code_bytes']} bytes")
        records.append(result)
    if args.json:
        args.json.parent.mkdir(parents=True, exist_ok=True)
        args.json.write_text(json.dumps({'scope': 'decoder consistency only; not semantic or ABI verification',
                                         'audits': records}, indent=2, sort_keys=True) + '\n')
    return 0


if __name__ == '__main__':
    sys.exit(main())
