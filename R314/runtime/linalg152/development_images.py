#!/usr/bin/env python3
"""Development only: assemble first-party source and freeze R0/R2 images."""
from pathlib import Path
import subprocess as S,struct,hashlib,tempfile
R=Path(__file__).resolve().parents[2];D=Path(__file__).parent
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
with tempfile.TemporaryDirectory() as td:
 p=Path(td)/'la.o';S.run(['as','--64','-o',p,D/'linalg152.S'],check=True);S.run(['strip','--strip-unneeded',p],check=True);raw=p.read_bytes()
 assert raw[:4]==b'\x7fELF' and len(raw)<49152
 head=b'KRUIMG1\0'+struct.pack('<IIIIII',len(raw)+64,len(raw),1,0,0,0)+struct.pack('<IIIIQQ',0,0,len(raw),4096,0,64)
 paths=[]
 for name,blob in [('libkru_linalg152.o.hex',raw),('libkru_linalg152.bundle.hex',head+raw)]:
  f=D/name;f.write_text(''.join(blob[i:i+32].hex(' ')+'\n' for i in range(0,len(blob),32)));paths.append(f)
 row=' '.join(['linalg152',*(str(x.relative_to(R)) for x in paths),*(sha(x) for x in paths),sha(p)])
 registry=R/'runtime/objects.tsv';lines=[s for s in registry.read_text().splitlines() if not s.startswith('linalg152 ')];registry.write_text('\n'.join(lines+[row])+'\n');print(row);print('object bytes',len(raw))
