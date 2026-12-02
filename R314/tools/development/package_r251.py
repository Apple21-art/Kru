#!/usr/bin/env python3
"""R251 deterministic source/binary manifest and ZIP creation.

Host-side release utility only. Never participates in native compiler builds.
"""
from pathlib import Path
from datetime import date
from zipfile import ZipFile,ZipInfo,ZIP_DEFLATED
import json,hashlib,os,stat,sys
ROOT=Path(__file__).resolve().parents[2]
OUTPUT=Path(sys.argv[1]).resolve() if len(sys.argv)>1 else ROOT.parent/'Kru-R251-Native-Working-Kit.zip'

def hash_file(p):
 h=hashlib.sha256()
 with p.open('rb') as f:
  for chunk in iter(lambda:f.read(65536),b''):h.update(chunk)
 return h.hexdigest()

def files():
 for p in sorted(ROOT.rglob('*')):
  if p.is_symlink():raise ValueError('symlinks not permitted in verified kit: '+str(p))
  if not p.is_file():continue
  if p.name in ('KIT.json','SHA256SUMS') and p.parent==ROOT:continue
  yield p

entries=[]
for p in files():
 entries.append({'path':p.relative_to(ROOT).as_posix(),'bytes':p.stat().st_size,'mode':stat.S_IMODE(p.stat().st_mode),'sha256':hash_file(p)})
metadata={
 'base':'Kru-R250-Native-Working-Kit.zip',
 'date':'2026-11-16',
 'version':'R251',
 'release':'native-ssa-wide-buffer-view-io-sqrt-signed-div-feature-migration',
 'status':'VERIFIED_INCREMENTAL_MIGRATION_LEGACY_RETIREMENT_BLOCKED',
 'scope':'SSAviaIR32 native buffers, zero-copy views, release, I/O, sqrt and signed div/rem; retirement gate intentionally RED (13 selected features pass, shift blocked); legacy build preserved',
 'file_count':len(entries),
 'content_bytes':sum(e['bytes'] for e in entries),
 'files':entries,
}
(ROOT/'KIT.json').write_text(json.dumps(metadata,sort_keys=False,separators=(',',':'))+'\n')
checks=[f'{hash_file(ROOT/"KIT.json")}  KIT.json']
checks.extend(f'{e["sha256"]}  {e["path"]}' for e in entries)
(ROOT/'SHA256SUMS').write_text('\n'.join(checks)+'\n')
OUTPUT.parent.mkdir(parents=True,exist_ok=True)
with ZipFile(OUTPUT,'w',ZIP_DEFLATED,compresslevel=7,allowZip64=True) as z:
 for path in [ROOT/'KIT.json',ROOT/'SHA256SUMS',*[ROOT/e['path'] for e in entries]]:
  zi=ZipInfo('Kru-R251-Native-Working-Kit/'+path.relative_to(ROOT).as_posix(),date_time=(2026,11,16,12,0,0))
  zi.create_system=3
  zi.external_attr=(stat.S_IFREG|stat.S_IMODE(path.stat().st_mode))<<16
  zi.compress_type=ZIP_DEFLATED
  z.writestr(zi,path.read_bytes(),compress_type=ZIP_DEFLATED,compresslevel=7)
print(f'Packaged {OUTPUT}: {len(entries)} hashed content files; {OUTPUT.stat().st_size} archive bytes; {metadata["content_bytes"]} bytes content')
