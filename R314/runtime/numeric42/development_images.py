#!/usr/bin/env python3
"""Freeze developer-assembled native ELF64/object bytes as first-party R0/R2 images.
NEVER used by Kru build/bootstrap/numeric commands (development tooling only).
"""
from pathlib import Path
import struct, sys, hashlib
root = Path(__file__).resolve().parent
assert len(sys.argv) == 3, 'usage: development_images.py NATIVE_ET_REL.o NATIVE_ET_EXEC.elf'
for artifact, prefix, elf_type in [(Path(sys.argv[1]),'kru_numeric42',1),(Path(sys.argv[2]),'kru_numeric42_cli',2)]:
    b = artifact.read_bytes()
    assert b[:4] == b'\x7fELF'
    assert struct.unpack_from('<H', b, 16)[0] == elf_type, artifact
    assert struct.unpack_from('<H', b, 18)[0] == 62
    assert len(b) < 49152
    head = b'KRUIMG1\0'+struct.pack('<IIIIII',len(b)+64,len(b),1,0,0,0)
    head += struct.pack('<IIIIQQ',0,0,len(b),4096,0,64)
    assert len(head)==64
    for name, payload in [((f'{prefix}.o.hex' if elf_type==1 else f'{prefix}.elf.hex'),b),(f'{prefix}.bundle.hex',head+b)]:
        (root/name).write_text('\n'.join(payload[i:i+32].hex(' ') for i in range(0,len(payload),32))+'\n')
    print(prefix, 'bytes',len(b),'sha256',hashlib.sha256(b).hexdigest())
