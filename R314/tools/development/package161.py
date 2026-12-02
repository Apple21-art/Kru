#!/usr/bin/env python3
"""Private deterministic R161 archives; immutable verified R160 preserved.
Working: every maintained current file. Full: complete R160 historical evidence
plus current files. Build caches and local developer dependencies are excluded.
"""
from pathlib import Path
from zipfile import ZipFile,ZipInfo,ZIP_DEFLATED
import argparse,hashlib,json,stat
R=Path(__file__).resolve().parents[2]
W=R.parents[1]
ap=argparse.ArgumentParser()
ap.add_argument('--baseline',type=Path,default=W/'deliverables/Kru-R160-Complete-Evidence.zip')
ap.add_argument('--output',type=Path,default=W/'deliverables')
args=ap.parse_args()
OUT=args.output.resolve();OUT.mkdir(parents=True,exist_ok=True)
BASE=args.baseline.resolve()
SKIP={'build','__pycache__','.git','.pytest_cache'}
sha=lambda b:hashlib.sha256(b).hexdigest()

def current():
 items={};dirs=set()
 for p in sorted(R.rglob('*')):
  rel=p.relative_to(R)
  if SKIP.intersection(rel.parts) or p.suffix=='.pyc' or p.name in {'SHA256SUMS','KIT.json','R161_FILE_CHANGES.json'}:continue
  if p.is_symlink():raise RuntimeError('unexpected symlink '+str(p))
  if p.is_dir():dirs.add(rel.as_posix())
  elif p.is_file():items[rel.as_posix()]=(p.read_bytes(),p.stat().st_mode&0o777)
 return items,dirs

def archive(path,items,dirs):
 manifest=''.join(sha(b)+'  '+name+'\n' for name,(b,mode) in sorted(items.items()))
 items=dict(items);items['SHA256SUMS']=(manifest.encode(),0o644)
 with ZipFile(path,'w',ZIP_DEFLATED,compresslevel=9) as z:
  for d in sorted(dirs):
   i=ZipInfo('Kru-R161/'+d.rstrip('/')+'/',(2026,11,8,12,0,0));i.create_system=3;i.external_attr=(stat.S_IFDIR|0o755)<<16;z.writestr(i,b'')
  for name,(b,mode) in sorted(items.items()):
   i=ZipInfo('Kru-R161/'+name,(2026,11,8,12,0,0));i.create_system=3;i.external_attr=(stat.S_IFREG|mode)<<16
   z.writestr(i,b,compress_type=ZIP_DEFLATED,compresslevel=9)
 with ZipFile(path) as z:
  assert z.testzip() is None
  for line in manifest.splitlines():
   h,n=line.split(None,1);assert sha(z.read('Kru-R161/'+n))==h
 return dict(filename=path.name,bytes=path.stat().st_size,sha256=sha(path.read_bytes()),files=len(items),manifest_entries=len(items)-1)

items,dirs=current()
full={};full_dirs=set(dirs)
with ZipFile(BASE) as z:
 for i in z.infolist():
  p=Path(i.filename);assert p.parts[0]=='Kru-R160' and '..' not in p.parts
  n='/'.join(p.parts[1:])
  if not n or n in {'SHA256SUMS','KIT.json'}:continue
  if i.is_dir():full_dirs.add(n)
  else:full[n]=(z.read(i),(i.external_attr>>16)&0o777 or 0o644)
old={n:sha(b) for n,(b,mode) in full.items()}
changes=[dict(path=n,before=old.get(n),after=sha(b)) for n,(b,mode) in sorted(items.items()) if old.get(n)!=sha(b)]
ch=json.dumps(dict(baseline='verified R160 complete evidence',candidate='R161',changes=changes),indent=2).encode()+b'\n'
items['R161_FILE_CHANGES.json']=(ch,0o644);full.update(items)
kit=dict(version='R161',profile='private-working-kit',guide='KRU.md',full_archive='Kru-R161-Complete-Evidence.zip',note='All current maintained source/test/runtime files; complete archive additionally preserves historical R160 material. Developer packages/build caches are excluded.')
items['KIT.json']=(json.dumps(kit,indent=2).encode()+b'\n',0o644)
full['KIT.json']=(json.dumps(dict(version='R161',profile='private-complete-evidence',guide='KRU.md'),indent=2).encode()+b'\n',0o644)
report=dict(working=archive(OUT/'Kru-R161-Working-Kit.zip',items,dirs),complete=archive(OUT/'Kru-R161-Complete-Evidence.zip',full,full_dirs),changed_or_new_current_files=len(changes))
(OUT/'R161-Package-Identity.json').write_text(json.dumps(report,indent=2)+'\n')
print(json.dumps(report))
