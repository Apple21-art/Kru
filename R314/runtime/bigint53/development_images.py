#!/usr/bin/env python3
"""Release developer only. Freeze freestanding ELF64 object as R0/R2 native images.
Not called by ./kru math51-object, no host assembler in normal builds.
"""
import hashlib,struct,sys
from pathlib import Path
p=Path(sys.argv[1]).read_bytes()
assert p[:4]==b'\x7fELF' and struct.unpack_from('<H',p,16)[0]==1
assert struct.unpack_from('<H',p,18)[0]==62 and len(p)<49152
header=b'KRUIMG1\0'+struct.pack('<IIIIII',len(p)+64,len(p),1,0,0,0)+struct.pack('<IIIIQQ',0,0,len(p),4096,0,64)
assert len(header)==64
folder=Path(__file__).parent
for filename,blob in [('libkru_bigint53.o.hex',p),('libkru_bigint53.bundle.hex',header+p)]:
 path=folder/filename
 path.write_text(''.join(blob[i:i+32].hex(' ')+'\n' for i in range(0,len(blob),32)))
 print(filename,hashlib.sha256(path.read_bytes()).hexdigest())
print('ELF',hashlib.sha256(p).hexdigest(),'bytes',len(p))
