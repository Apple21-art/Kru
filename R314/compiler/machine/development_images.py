#!/usr/bin/env python3
"""Offline development packaging only. Never used by Kru bootstrap/build.
Run after as/ld -s commands documented in README; freezes complete ELF literals.
"""
from pathlib import Path
import struct, sys
root=Path(__file__).resolve().parent
b=Path(sys.argv[1]).read_bytes()
assert b[:4]==b'\x7fELF'
entry=struct.unpack_from('<Q',b,24)[0]
assert entry==4096 and len(b)<=49152
# R2 version-1 header; one dense module at offset zero, payload at byte 64;
# image already contains ELF headers, entry and addresses; no relocations.
header=b'KRUIMG1\0'+struct.pack('<IIIIII',len(b)+64,len(b),1,0,0,0)+struct.pack('<IIIIQQ',0,0,len(b),4096,0,64)
assert len(header)==64
for name,data in [('machine37.elf.hex',b),('machine37.bundle.hex',header+b)]:
    (root/name).write_text('\n'.join(data[i:i+32].hex(' ') for i in range(0,len(data),32))+'\n')
