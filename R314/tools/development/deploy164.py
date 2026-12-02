#!/usr/bin/env python3
"""Offline daily-use packaging, retaining production math/compiler/recovery."""
from pathlib import Path
from zipfile import ZipFile,ZipInfo,ZIP_DEFLATED
import argparse,hashlib,json,os,re,stat,tempfile
ROOT=Path(__file__).resolve().parents[2]
sha=lambda b:hashlib.sha256(b).hexdigest()
README='''Kru R164 daily-use installation, Linux x86-64

Contains all current source math libraries, compiler/IR modes, source imports,
native object/link, numeric41/numeric streaming, all15 runtime object libraries,
the latest authenticated math pack, R164 complex/number source APIs, and original R0/R2 bootstrap/repair witnesses.

 ./kru fast-build program.kru program
 ./kru build program.kru program
 ./kru bootstrap
 ./kru runtime list
 ./kru runtime object science164 science.o
runtime/pack164/loader.elf runtime/pack164/math164.kpack ID [INTEGER_BITS...]

Imports/compatibility paths require Bash/coreutils. Direct no-import builds and
released numeric paths run natively. Production needs no host compiler, Python,
assembler, JIT, daemon, GC or VM. Existing language/ABI limits still apply.
The loader is first-party native assembly; the mathematical source is Kru.

Developer commands (test/examples/bench/audit/conformance), implementation source,
old packs and research/evidence are in the Working Kit. This is a packaging split;
it does not reduce the memory of an algorithm or remove a numerical routine.
All installed production bytes and pin checks are retained unchanged. No compressed
archive is parsed during normal compilation or mathematical execution.

Authenticate archive/CLI against a trusted external checksum/signature. The local
manifest is an inventory and cannot establish publisher trust by itself. Installed
content bytes, filesystem block allocation and resident RAM are different measures.
'''
def selected(root=ROOT):
 root=Path(root);paths={'kru','VERSION','compiler/pins.sh','compiler/fused/pins.sh','compiler/native_driver/pins.sh','runtime/objects.tsv','compiler/modules163/pins.sh','compiler/prebuilt/kru-modules163.elf'}
 for folder in ['tools/cli','tools/modules']:
  paths.update(p.relative_to(root).as_posix() for p in (root/folder).glob('*.sh'))
 for folder in ['compiler/bootstrap/seed','compiler/bootstrap/image']:
  paths.update(p.relative_to(root).as_posix() for p in (root/folder).iterdir() if p.suffix in ['.hex','.elf'])
 for folder,name in [('frontend','source37'),('ssa','ssa37'),('machine','machine37'),('object','elf-object34'),('link','elf-link37')]:
  paths.update([f'compiler/{folder}/{name}.bundle.hex',f'compiler/prebuilt/kru-{name}.elf'])
 paths.add('compiler/prebuilt/kru-fused74.elf')
 for pattern in ['compiler/fused/*.part*.hex','compiler/native_driver/driver75.part*.hex','compiler/modules163/pins.sh','compiler/prebuilt/kru-modules163.elf']:
  paths.update(p.relative_to(root).as_posix() for p in root.glob(pattern))
 for line in (root/'runtime/objects.tsv').read_text().splitlines():
  if line and not line.startswith('#'):
   _,image,bundle,ih,bh,_=line.split();paths.update([image,bundle])
   if sha((root/image).read_bytes())!=ih or sha((root/bundle).read_bytes())!=bh:raise ValueError('runtime pin mismatch '+image)
 for n in [41,42]:
  paths.update([f'runtime/prebuilt/kru-numeric{n}.elf',f'runtime/numeric{n}/stream.sh',f'runtime/numeric{n}/kru_numeric{n}_cli.elf.hex',f'runtime/numeric{n}/kru_numeric{n}_cli.bundle.hex'])
 for folder in ['stdlib','include']:
  paths.update(p.relative_to(root).as_posix() for p in (root/folder).rglob('*') if p.is_file() and not any(x.startswith('.') for x in p.relative_to(root).parts))
 v=164
 paths.update([f'runtime/pack{v}/loader.elf',f'runtime/pack{v}/math{v}.kpack',f'runtime/pack{v}/FUNCTIONS.tsv',f'runtime/pack{v}/SHA256SUMS',f'runtime/pack{v}/provider.kru'])
 for n in paths:
  if not (root/n).is_file() or (root/n).is_symlink():raise ValueError('missing/unsafe file: '+n)
 return sorted(paths)
def inventory(root=ROOT):
 root=Path(root)
 def pin(file,key):
  m=re.search('^'+re.escape(key)+'=([0-9a-f]{64})$',(root/file).read_text(),re.M)
  if not m:raise ValueError('missing pin '+key)
  return m[1]
 def check(n,h):
  if sha((root/n).read_bytes())!=h:raise ValueError('pin mismatch '+n)
 check('kru',pin('compiler/native_driver/pins.sh','native75_digest'))
 check('compiler/prebuilt/kru-fused74.elf',pin('compiler/fused/pins.sh','fused74_digest'))
 for folder,name,key in [('frontend','source37','source37'),('ssa','ssa37','ssa37'),('machine','machine37','machine37'),('object','elf-object34','mach34_obj'),('link','elf-link37','link37')]:
  check(f'compiler/{folder}/{name}.bundle.hex',pin('compiler/pins.sh',key+'_bundle_digest'));check(f'compiler/prebuilt/kru-{name}.elf',pin('compiler/pins.sh',key+'_elf_digest'))
 check('compiler/prebuilt/kru-modules163.elf',pin('compiler/modules163/pins.sh','modules163_digest'))
 pack_members=set()
 for line in (root/'runtime/pack164/SHA256SUMS').read_text().splitlines():
  h,n=line.split(None,1)
  if n not in ('loader.elf','math164.kpack') or n in pack_members:raise ValueError('unexpected pack manifest member '+n)
  pack_members.add(n)
  check('runtime/pack164/'+n,h)
 if pack_members!={'loader.elf','math164.kpack'}:raise ValueError('incomplete pack manifest')
 rows=[]
 for n in selected(root):
  p=root/n;b=p.read_bytes();rows.append(dict(path=n,bytes=len(b),sha256=sha(b),mode=p.stat().st_mode&0o777))
 return dict(profile='daily-use-production',release='R164',content_bytes=sum(r['bytes'] for r in rows),files=rows,developer_material='Working Kit')
def create(destination,archive,root=ROOT):
 destination=Path(destination).resolve();archive=Path(archive).resolve();root=Path(root).resolve()
 if destination.exists() or archive.exists():raise FileExistsError('destination/archive exists')
 m=inventory(root);payload={r['path']:((root/r['path']).read_bytes(),r['mode']) for r in m['files']}
 payload['README.txt']=(README.encode(),0o644);payload['DEPLOYMENT.json']=((json.dumps(m,indent=2)+'\n').encode(),0o644)
 payload['SHA256SUMS']=(''.join(sha(b)+'  '+n+'\n' for n,(b,mode) in sorted(payload.items())).encode(),0o644)
 destination.parent.mkdir(parents=True,exist_ok=True);archive.parent.mkdir(parents=True,exist_ok=True)
 with tempfile.TemporaryDirectory(prefix='.deploy164-',dir=destination.parent) as td:
  t=Path(td)/'root';t.mkdir()
  for n,(b,mode) in payload.items():p=t/n;p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(b);p.chmod(mode)
  with ZipFile(archive,'x',compression=ZIP_DEFLATED,compresslevel=9) as z:
   for n,(b,mode) in sorted(payload.items()):
    i=ZipInfo('Kru-R164/'+n,(2026,11,10,12,0,0));i.create_system=3;i.external_attr=(stat.S_IFREG|mode)<<16;z.writestr(i,b,compress_type=ZIP_DEFLATED,compresslevel=9)
  os.rename(t,destination)
 return m
if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('--output',type=Path,required=True);p.add_argument('--archive',type=Path,required=True);a=p.parse_args();m=create(a.output,a.archive);print(json.dumps(dict(bytes=m['content_bytes'],files=len(m['files']),archive_bytes=a.archive.stat().st_size)))
