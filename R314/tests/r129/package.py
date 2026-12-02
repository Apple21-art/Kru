#!/usr/bin/env python3
"""Offline R129 full-release ZIP packager; no role in native compilation."""
from pathlib import Path
import hashlib
import re
import zipfile

ROOT=Path(__file__).resolve().parents[2]
DEST=Path('/mnt/data/Kru-R129-Mixed-Width-Integer-Returns-Full.zip')
SKIP={'build','.git','__pycache__','.pytest_cache','.mypy_cache'}

def include(p):
    r=p.relative_to(ROOT)
    if any(part in SKIP for part in r.parts):return False
    if r.name.endswith('.pyc') or r.name=='SHA256SUMS':return False
    # Keep matched R123 raw benchmark evidence; exclude earlier workspace
    # evidence that may be enormous or environment specific.
    if r.parts[0]=='evidence' and (len(r.parts)<2 or r.parts[1] not in ('r123','r124','r125','r126','r127','r128','r129')):return False
    return True

def sha(b): return hashlib.sha256(b).hexdigest()

def assert_pinned(path, pin_file, key):
    m=re.search(r'(?m)^'+key+r'=([0-9a-f]{64})$',(ROOT/pin_file).read_text())
    assert m,(path,'missing pin',key)
    assert sha((ROOT/path).read_bytes())==m.group(1),(path,'unexpected hash')

pin_map=[
 ('kru','compiler/native_driver/pins.sh','native75_digest'),
 ('compiler/prebuilt/kru-fused74.elf','compiler/fused/pins.sh','fused74_digest'),
 ('compiler/prebuilt/kru-machine37.elf','compiler/pins.sh','machine37_elf_digest'),
 ('compiler/machine/machine37.bundle.hex','compiler/pins.sh','machine37_bundle_digest'),
 ('compiler/prebuilt/kru-source37.elf','compiler/pins.sh','source37_elf_digest'),
 ('compiler/prebuilt/kru-ssa37.elf','compiler/pins.sh','ssa37_elf_digest'),
 ('compiler/prebuilt/kru-elf-object34.elf','compiler/pins.sh','mach34_obj_elf_digest'),
 ('compiler/prebuilt/kru-elf-link37.elf','compiler/pins.sh','link37_elf_digest'),
]
for args in pin_map: assert_pinned(*args)
files=sorted((p for p in ROOT.rglob('*') if p.is_file() and include(p)),key=lambda p:p.relative_to(ROOT).as_posix())
checks=''.join(f'{sha(p.read_bytes())}  {p.relative_to(ROOT).as_posix()}\n' for p in files)
(ROOT/'SHA256SUMS').write_text(checks)
files.append(ROOT/'SHA256SUMS')
with zipfile.ZipFile(DEST,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=8) as z:
    for p in files:
        rel=p.relative_to(ROOT).as_posix()
        info=zipfile.ZipInfo('Kru-R129-Full/'+rel,date_time=(2026,10,29,18,0,0))
        info.compress_type=zipfile.ZIP_DEFLATED
        info.external_attr=((0o100755 if p.stat().st_mode & 0o111 else 0o100644)<<16)
        z.writestr(info,p.read_bytes(),compress_type=zipfile.ZIP_DEFLATED,compresslevel=8)
with zipfile.ZipFile(DEST) as z:
    assert z.testzip() is None
    assert len(z.namelist())==len(files)
print(DEST,DEST.stat().st_size,'bytes',len(files),'files',sha(DEST.read_bytes()))
