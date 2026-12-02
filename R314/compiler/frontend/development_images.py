#!/usr/bin/env python3
"""Offline development packaging only; never a Kru compilation dependency.

Repackages an already assembled freestanding ELF as literal R0/R2 source
images. Normal Kru bootstrap reconstructs and verifies these pinned bytes.
"""
import pathlib
import struct
import sys

root = pathlib.Path(__file__).resolve().parent
elf = pathlib.Path(sys.argv[1]).read_bytes()
assert elf[:4] == b'\x7fELF' and len(elf) <= 49152
entry = struct.unpack_from('<Q', elf, 24)[0]
header = b'KRUIMG1\0' + struct.pack('<IIIIII', len(elf)+64, len(elf), 1, 0, 0, 0)
header += struct.pack('<IIIIQQ', 0, 0, len(elf), 4096, 0, 64)
assert len(header) == 64
for name, payload in [('source37.elf.hex', elf), ('source37.bundle.hex', header+elf)]:
    (root/name).write_text('\n'.join(payload[i:i+32].hex(' ') for i in range(0,len(payload),32))+'\n')
