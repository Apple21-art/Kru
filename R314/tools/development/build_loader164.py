#!/usr/bin/env python3
"""Offline origination of the pinned prototype executable; not a runtime step."""
from pathlib import Path
import hashlib,json,subprocess as S
R=Path(__file__).resolve().parents[2];D=R/'build/pack164-origin';D.mkdir(parents=True,exist_ok=True)
O=R/'runtime/pack164';O.mkdir(parents=True,exist_ok=True)
S.run(['as','--64','-I',str(R),'-o',str(D/'loader.o'),str(R/'compiler/pack164/loader.S')],check=True)
S.run(['ld','-s','--build-id=none','-z','noexecstack','-o',str(O/'loader.elf'),str(D/'loader.o')],check=True)
paths=['compiler/pack164/loader.S','compiler/pack164/catalog.inc','compiler/native_driver/sha256.S',
       'runtime/pack164/loader.elf','runtime/pack164/math164.kpack']
rows=[dict(path=p,bytes=(R/p).stat().st_size,sha256=hashlib.sha256((R/p).read_bytes()).hexdigest()) for p in paths]
(O/'SHA256SUMS').write_text(''.join(r['sha256']+'  '+Path(r['path']).name+'\n' for r in rows if r['path'].startswith('runtime/')))
E=R/'docs/evidence/r164/pack-identity';E.mkdir(parents=True,exist_ok=True)
(E/'identity.json').write_text(json.dumps(rows,indent=2)+'\n')
print(json.dumps([r for r in rows if r['path'].startswith('runtime/')]))
