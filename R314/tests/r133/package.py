#!/usr/bin/env python3
"""Offline full R132 ZIP packager, with verified stage pins and per-file manifest.
Not part of the first-party native build path.
"""
from pathlib import Path
import hashlib, re, zipfile
ROOT=Path(__file__).resolve().parents[2]
OUT=Path('/mnt/data/Kru-R133-Source-Binary64-Bit-Intrinsics-Full.zip')
SKIP={'build','.git','__pycache__','.pytest_cache','.mypy_cache'}
KEEP_EVIDENCE={'r123','r124','r125','r126','r127','r128','r129','r130','r131','r132','r133'}
def include(p):
 r=p.relative_to(ROOT)
 if any(x in SKIP for x in r.parts):return False
 if r.name.endswith('.pyc') or r.name=='SHA256SUMS':return False
 if r.parts[0]=='evidence' and (len(r.parts)<2 or r.parts[1] not in KEEP_EVIDENCE):return False
 return True
def sha(b):return hashlib.sha256(b).hexdigest()
def pinned(path,pins,key):
 match=re.search(r'(?m)^'+key+r'=([0-9a-f]{64})$',(ROOT/pins).read_text())
 assert match,(pins,key)
 assert sha((ROOT/path).read_bytes())==match.group(1),(path,'pin mismatch')
for spec in [
 ('kru','compiler/native_driver/pins.sh','native75_digest'),
 ('compiler/prebuilt/kru-fused74.elf','compiler/fused/pins.sh','fused74_digest'),
 ('compiler/prebuilt/kru-machine37.elf','compiler/pins.sh','machine37_elf_digest'),
 ('compiler/machine/machine37.bundle.hex','compiler/pins.sh','machine37_bundle_digest'),
 ('compiler/prebuilt/kru-source37.elf','compiler/pins.sh','source37_elf_digest'),
 ('compiler/prebuilt/kru-ssa37.elf','compiler/pins.sh','ssa37_elf_digest'),
 ('compiler/prebuilt/kru-elf-object34.elf','compiler/pins.sh','mach34_obj_elf_digest'),
 ('compiler/prebuilt/kru-elf-link37.elf','compiler/pins.sh','link37_elf_digest')]:pinned(*spec)
files=sorted((p for p in ROOT.rglob('*') if p.is_file() and include(p)),key=lambda p:p.relative_to(ROOT).as_posix())
manifest=''.join(f'{sha(p.read_bytes())}  {p.relative_to(ROOT).as_posix()}\n' for p in files)
(ROOT/'SHA256SUMS').write_text(manifest)
files.append(ROOT/'SHA256SUMS')
with zipfile.ZipFile(OUT,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=8) as z:
 for p in files:
  content=p.read_bytes()
  rel=p.relative_to(ROOT).as_posix()
  info=zipfile.ZipInfo('Kru-R133-Full/'+rel,date_time=(2026,10,29,20,0,0))
  info.compress_type=zipfile.ZIP_DEFLATED
  info.external_attr=((0o100755 if p.stat().st_mode&0o111 else 0o100644)<<16)
  z.writestr(info,content,compress_type=zipfile.ZIP_DEFLATED,compresslevel=8)
with zipfile.ZipFile(OUT) as z:
 assert z.testzip() is None
 assert len(z.namelist())==len(files)
 print('R133 full ZIP',OUT,'size',OUT.stat().st_size,'files',len(files),'sha256',sha(OUT.read_bytes()))
