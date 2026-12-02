#!/usr/bin/env python3
"""Offline artifact packaging; production compiler does not use Python."""
from pathlib import Path
import hashlib,re,json,zipfile
ROOT=Path(__file__).resolve().parents[2]
OUT=Path('/mnt/data')
FULL=OUT/'Kru-R122-Native-Machine-ABI-Full.zip'
SMALL=OUT/'Kru-R122-Machine-Code-Only.zip'

def sha(v):return hashlib.sha256(v).hexdigest()
def keep(rel):
 if any(x in {'build','__pycache__','.git','.pytest_cache','.mypy_cache','evidence'} for x in rel.parts):return False
 if rel.name.endswith('.pyc') or rel.name in {'SHA256SUMS'}:return False
 return True
allpaths=sorted((p for p in ROOT.rglob('*') if p.is_file() and keep(p.relative_to(ROOT))),key=lambda p:p.relative_to(ROOT).as_posix())
(ROOT/'SHA256SUMS').write_text(''.join(f'{sha(p.read_bytes())}  {p.relative_to(ROOT).as_posix()}\n' for p in allpaths))
with zipfile.ZipFile(FULL,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=8,allowZip64=True) as z:
 for p in allpaths+[ROOT/'SHA256SUMS']:
  z.write(p,'Kru-R122-Full/'+p.relative_to(ROOT).as_posix())
needed=['kru','compiler/prebuilt/kru-fused74.elf','compiler/prebuilt/kru-elf-link37.elf','compiler/prebuilt/kru-elf-object34.elf','compiler/prebuilt/kru-machine37.elf','compiler/frontend/source37.bundle.hex','compiler/ssa/ssa37.bundle.hex','compiler/machine/machine37.bundle.hex','compiler/object/elf-object34.bundle.hex','compiler/link/elf-link37.bundle.hex']
mapkeys={'kru':('compiler/native_driver/pins.sh','native75_digest'),
 'compiler/prebuilt/kru-fused74.elf':('compiler/fused/pins.sh','fused74_digest'),
 'compiler/prebuilt/kru-machine37.elf':('compiler/pins.sh','machine37_elf_digest'),
 'compiler/prebuilt/kru-elf-link37.elf':('compiler/pins.sh','link37_elf_digest'),
 'compiler/prebuilt/kru-elf-object34.elf':('compiler/pins.sh','mach34_obj_elf_digest'),
 'compiler/frontend/source37.bundle.hex':('compiler/pins.sh','source37_bundle_digest'),
 'compiler/ssa/ssa37.bundle.hex':('compiler/pins.sh','ssa37_bundle_digest'),
 'compiler/machine/machine37.bundle.hex':('compiler/pins.sh','machine37_bundle_digest'),
 'compiler/object/elf-object34.bundle.hex':('compiler/pins.sh','mach34_obj_bundle_digest'),
 'compiler/link/elf-link37.bundle.hex':('compiler/pins.sh','link37_bundle_digest')}
items={p:(ROOT/p).read_bytes() for p in needed}
for name,data in items.items():
 filename,key=mapkeys[name]
 match=re.search('(?m)^'+key+'=([0-9a-f]{64})$',(ROOT/filename).read_text())
 assert match and match.group(1)==sha(data),f'Bad pin {name}'
with zipfile.ZipFile(OUT/'Kru-R121-Machine-Code-Only.zip') as old:
 items['runtime/objects/libkru_lowmul109.o']=old.read('Kru-R121-Machine-Code-Only/runtime/objects/libkru_lowmul109.o')
items['tests/r122/fixtures/pair-42.krmach']=(ROOT/'tests/r122/fixtures/pair-42.krmach').read_bytes()
items['README.txt']=("Kru R122, standalone Linux x86-64 first-party machine-code compiler.\n"
                   "kru fast-build source.kru executable\n"
                   "kru build source.kru executable\n"
                   "New verified native machine opcodes: CALL2=39 and RET2=38.\n"
                   "They are untyped KRMACH31 backend operations only; typed Kru source lowering is not implemented.\n"
                   "compiler/prebuilt/kru-machine37.elf < tests/r122/fixtures/pair-42.krmach > /tmp/pair.elf\n"
                   "chmod +x /tmp/pair.elf; /tmp/pair.elf # exit 42\n"
                   "No C/Python/GCC/Clang/LLVM or host assembler is needed to operate this distribution.\n"
                   "Four broader R6 language families and source self-hosting remain incomplete.\n").encode()
info={'release':'R122','purpose':'verified two-GPR call and return in first-party native Machine IR',
      'supported_machine_IR':'untyped KRMACH31 only; existing typed stream is unchanged',
      'new_opcodes':{'38':'RET2: RAX=vreg[dst]; RDX=vreg[a]','39':'CALL2: vreg[dst]=RAX; vreg[dst+1]=RDX'},
      'tests':'331 positive executable cases; 9 fail-closed invalid cases; R110-R121 compiler suites; 6 binary-parity scalar fixtures',
      'unresolved':['typed source-level two-i64 aggregate returns','general aggregate ABI','reference parameters','traits/generics','runtime strings','self-hosting from Kru source','speed superiority versus GCC/Clang/GMP'],
      'files':[{'name':k,'size':len(v),'sha256':sha(v)} for k,v in sorted(items.items())]}
items['MANIFEST.json']=(json.dumps(info,indent=2,sort_keys=True)+'\n').encode()
with zipfile.ZipFile(SMALL,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=8) as z:
 for p,content in sorted(items.items()):
  zi=zipfile.ZipInfo('Kru-R122-Machine-Code-Only/'+p)
  zi.compress_type=zipfile.ZIP_DEFLATED
  zi.external_attr=((0o100755 if p=='kru' or p.startswith('compiler/prebuilt/') else 0o100644)<<16)
  z.writestr(zi,content,compress_type=zipfile.ZIP_DEFLATED,compresslevel=8)
for p in (FULL,SMALL):
 with zipfile.ZipFile(p) as z:assert z.testzip() is None
 print(p, p.stat().st_size,sha(p.read_bytes()))
