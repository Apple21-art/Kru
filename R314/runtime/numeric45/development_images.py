#!/usr/bin/env python3
"""Development-only R45 object freezing. Never part of normal Kru builds.

The literal ELF bytes become two R0/R2 source images reconstructed by the
existing first-party machine-byte bootstraps. Deterministic basename required
for full byte identity with the reference GNU ld release environment.
"""
import hashlib
import struct
import sys
from pathlib import Path

object_file=Path(sys.argv[1]); root=Path(__file__).resolve().parent
payload=object_file.read_bytes()
assert payload[:4]==b'\x7fELF' and struct.unpack_from('<H',payload,16)[0]==1
assert struct.unpack_from('<H',payload,18)[0]==62 and len(payload)<49152
head=b'KRUIMG1\0'+struct.pack('<IIIIII',len(payload)+64,len(payload),1,0,0,0)
head+=struct.pack('<IIIIQQ',0,0,len(payload),4096,0,64)
assert len(head)==64
for name,contents in [('libkru_numeric45.o.hex',payload),('libkru_numeric45.bundle.hex',head+payload)]:
    (root/name).write_text('\n'.join(contents[i:i+32].hex(' ') for i in range(0,len(contents),32))+'\n')
    print(name,len(contents),hashlib.sha256((root/name).read_bytes()).hexdigest())
print('native-object-sha256',hashlib.sha256(payload).hexdigest())
