#!/usr/bin/env python3
"""Offline development packaging; NOT a normal compiler dependency."""
from pathlib import Path
import hashlib,json,re,zipfile
ROOT=Path(__file__).resolve().parents[2];OUT=Path('/mnt/data')
FULL=OUT/'Kru-R121-Native-Packed-Returns-Full.zip';SMALL=OUT/'Kru-R121-Machine-Code-Only.zip'
def sha(data):return hashlib.sha256(data).hexdigest()
def keep(rel):
 if any(x in ('build','__pycache__','.git','.pytest_cache','.mypy_cache') for x in rel.parts):return False
 if rel.name.endswith('.pyc') or rel.name in ('SHA256SUMS','package119.py','package120.py','measure119.py','measure118.py','package118.py'):return False
 return True
paths=sorted((p for p in ROOT.rglob('*') if p.is_file() and keep(p.relative_to(ROOT))),key=lambda p:p.relative_to(ROOT).as_posix())
manifest=''.join(f'{sha(p.read_bytes())}  {p.relative_to(ROOT).as_posix()}\n' for p in paths)
(ROOT/'SHA256SUMS').write_text(manifest)
with zipfile.ZipFile(FULL,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=8,allowZip64=True) as z:
 for p in paths+[ROOT/'SHA256SUMS']:
  z.write(p,'Kru-R121-Full/'+p.relative_to(ROOT).as_posix())
required=['kru','compiler/prebuilt/kru-fused74.elf','compiler/prebuilt/kru-elf-link37.elf','compiler/prebuilt/kru-elf-object34.elf','compiler/frontend/source37.bundle.hex','compiler/ssa/ssa37.bundle.hex','compiler/machine/machine37.bundle.hex','compiler/object/elf-object34.bundle.hex','compiler/link/elf-link37.bundle.hex']
pinmaps={'kru':('compiler/native_driver/pins.sh','native75_digest'),'compiler/prebuilt/kru-fused74.elf':('compiler/fused/pins.sh','fused74_digest'),'compiler/prebuilt/kru-elf-link37.elf':('compiler/pins.sh','link37_elf_digest'),'compiler/prebuilt/kru-elf-object34.elf':('compiler/pins.sh','mach34_obj_elf_digest'),'compiler/frontend/source37.bundle.hex':('compiler/pins.sh','source37_bundle_digest'),'compiler/ssa/ssa37.bundle.hex':('compiler/pins.sh','ssa37_bundle_digest'),'compiler/machine/machine37.bundle.hex':('compiler/pins.sh','machine37_bundle_digest'),'compiler/object/elf-object34.bundle.hex':('compiler/pins.sh','mach34_obj_bundle_digest'),'compiler/link/elf-link37.bundle.hex':('compiler/pins.sh','link37_bundle_digest')}
items={p:(ROOT/p).read_bytes() for p in required}
for p,data in items.items():
 pinfile,key=pinmaps[p]; m=re.search('(?m)^'+key+'=([0-9a-f]{64})$',(ROOT/pinfile).read_text())
 assert m and m.group(1)==sha(data),f'pin mismatch {p}'
with zipfile.ZipFile(OUT/'Kru-R120-Machine-Code-Only.zip') as prev:
 items['runtime/objects/libkru_lowmul109.o']=prev.read('Kru-R120-Machine-Code-Only/runtime/objects/libkru_lowmul109.o')
info={'release':'R121','target':'Linux x86-64 SysV','kind':'first-party SHA-pinned machine code','normal_compilation_requires_GCC_Clang_C_Python_LLVM_assembler':False,'requires_libc':False,'fixed_subset':'nominal packed two-field i32/u32 aggregate return through one RAX integer eightbyte','tests':['7 positive direct/linked/replay fixtures','8 atomic rejection cases','100 randomized GCC and Clang -O2 value oracles','36 positive conformance witnesses; 4 unresolved broad gaps','R0/R2 bootstrap; selected regressions; 14 showcases'], 'unresolved':['general aggregate ABI and real cross-object interoperability','reference parameters','traits/generics','runtime strings','Kru-source self-hosting','general GCC/Clang/GMP speed parity'],'files':[{'path':p,'size':len(d),'sha256':sha(d)} for p,d in sorted(items.items())]}
items['MANIFEST.json']=(json.dumps(info,sort_keys=True,indent=2)+'\n').encode()
items['README.txt']=("Kru R121 machine-code-only Linux x86-64 compiler.\n"
 "./kru fast-build source.kru executable\n./kru build source.kru executable\n"
 "New: packed two-i32/u32 integer-eightbyte return through RAX with nominal type checks.\n"
 "No C/Python/GCC/Clang/LLVM or host assembler in normal compilation.\n"
 "Not full R6; general aggregates, references, traits and strings remain open.\n").encode()
with zipfile.ZipFile(SMALL,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=8) as z:
 for p,d in sorted(items.items()):
  meta=zipfile.ZipInfo('Kru-R121-Machine-Code-Only/'+p)
  meta.compress_type=zipfile.ZIP_DEFLATED
  meta.external_attr=((0o100755 if p=='kru' or p.startswith('compiler/prebuilt/') else 0o100644)<<16)
  z.writestr(meta,d,compress_type=zipfile.ZIP_DEFLATED,compresslevel=8)
for p in (FULL,SMALL):
 with zipfile.ZipFile(p) as z: assert z.testzip() is None
 print(p,p.stat().st_size, sha(p.read_bytes()))
