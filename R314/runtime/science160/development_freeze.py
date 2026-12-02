#!/usr/bin/env python3
"""Explicit developer origination only; normal builds consume pinned bytes.

Regenerates this directory's assembly/object/bundle and emits the registry row
for the integrator. This script deliberately never changes runtime/objects.tsv.
"""
import hashlib
import json
from pathlib import Path
import struct
import subprocess as S
import tempfile

D=Path(__file__).resolve().parent
ROOT=D.parents[1]
FLAGS=['-O2','-std=c11','-march=x86-64','-mtune=generic','-mno-avx','-mno-fma',
       '-ffp-contract=off','-fno-ident','-fno-merge-constants','-ffreestanding','-fno-builtin',
       '-fno-stack-protector','-fno-asynchronous-unwind-tables','-fno-unwind-tables',
       '-fPIC','-Wall','-Wextra','-Werror']
sha=lambda b:hashlib.sha256(b).hexdigest()
source=D/'kru_science160.c'
asm=D/'kru_science160.S'
S.run(['gcc',*FLAGS,'-S',str(source),'-o',str(asm)],check=True,cwd=ROOT)
with tempfile.TemporaryDirectory() as td:
    obj=Path(td)/'science160.o'
    S.run(['as','--64','-o',str(obj),str(asm)],check=True)
    S.run(['strip','--strip-unneeded',str(obj)],check=True)
    assert not S.check_output(['nm','-u',str(obj)])
    raw=obj.read_bytes()
    assert raw[:4]==b'\x7fELF' and struct.unpack_from('<HH',raw,16)==(1,62)
    assert len(raw)<49152
    sections=S.check_output(['size','-A',str(obj)],text=True)
    sizes={parts[0]:int(parts[1]) for line in sections.splitlines()
           if len(parts:=line.split())==3 and parts[0].startswith('.')}
    assert sizes.get('.data',0)==0 and sizes.get('.bss',0)==0
    exports=S.check_output(['nm','-g','--defined-only',str(obj)],text=True)
    assert len(exports.splitlines())==24
    header=b'KRUIMG1\0'+struct.pack('<IIIIII',len(raw)+64,len(raw),1,0,0,0)+struct.pack('<IIIIQQ',0,0,len(raw),4096,0,64)
    paths=[]
    for name,blob in [('libkru_science160.o.hex',raw),('libkru_science160.bundle.hex',header+raw)]:
        path=D/name
        path.write_text(''.join(blob[i:i+32].hex(' ')+'\n' for i in range(0,len(blob),32)))
        paths.append(path)
    row=' '.join(['science160',*[str(p.relative_to(ROOT)) for p in paths],
                  *[sha(p.read_bytes()) for p in paths],sha(raw)])
    manifest={'compiler':S.check_output(['gcc','--version'],text=True).splitlines()[0],
              'flags':FLAGS,'source_sha256':sha(source.read_bytes()),
              'header_sha256':sha((ROOT/'include/kru_science160.h').read_bytes()),
              'assembly_sha256':sha(asm.read_bytes()),'object_sha256':sha(raw),
              'object_bytes':len(raw),'sections':sizes,'exports':exports.splitlines(),
              'undefined_symbols':[],'registry_row':row}
    (D/'manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
    print(row)
    print(json.dumps({'object_bytes':len(raw),'sections':sizes,'exports':len(exports.splitlines())}))
