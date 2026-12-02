#!/usr/bin/env python3
"""Optional development-time conversion of an audited x86-64 relocatable object
into literal R0/R2 reconstruction images. Never invoked by normal ./kru.
"""
from pathlib import Path
import struct,hashlib,sys
folder=Path(__file__).parent
p=Path(sys.argv[1]).read_bytes()
assert p[:4]==b'\x7fELF' and struct.unpack_from('<H',p,16)[0]==1
assert struct.unpack_from('<H',p,18)[0]==62 and len(p)<49152
head=b'KRUIMG1\0'+struct.pack('<IIIIII',len(p)+64,len(p),1,0,0,0)
head+=struct.pack('<IIIIQQ',0,0,len(p),4096,0,64)
assert len(head)==64
for name,blob in (('libkru_lowp49.o.hex',p),('libkru_lowp49.bundle.hex',head+p)):
 path=folder/name
 path.write_text(''.join(blob[i:i+32].hex(' ')+'\n' for i in range(0,len(blob),32)))
 print(name,hashlib.sha256(path.read_bytes()).hexdigest())
print('original-object',hashlib.sha256(p).hexdigest(),len(p))
