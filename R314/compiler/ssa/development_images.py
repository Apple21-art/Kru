#!/usr/bin/env python3
"""Offline literal image packaging, never invoked by bootstrap or compilation."""
from pathlib import Path
import struct, sys
root = Path(__file__).resolve().parent
blob = Path(sys.argv[1]).read_bytes()
assert blob[:4] == b'\x7fELF' and len(blob) <= 49152
entry = struct.unpack_from('<Q', blob, 24)[0]
header = b'KRUIMG1\0' + struct.pack('<IIIIII',len(blob)+64,len(blob),1,0,0,0)
header += struct.pack('<IIIIQQ',0,0,len(blob),entry,0,64)
assert len(header) == 64
for name, data in [('ssa37.elf.hex',blob), ('ssa37.bundle.hex',header+blob)]:
    (root/name).write_text('\n'.join(data[i:i+32].hex(' ') for i in range(0,len(data),32))+'\n')
