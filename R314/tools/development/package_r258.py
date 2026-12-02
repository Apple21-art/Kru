#!/usr/bin/env python3
"""R258 reproducible full/compact release. Host-only packaging; no runtime Python."""
import hashlib,json,stat,sys,zipfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
OUT=Path(sys.argv[1] if len(sys.argv)>1 else '/mnt/data').resolve(); OUT.mkdir(parents=True,exist_ok=True)
PREV=OUT/'Kru-R257-Compact-Development-Kit.zip'
if not PREV.is_file():raise SystemExit(f'Expected R257 compact baseline: {PREV}')

def include(p):
 r=p.relative_to(ROOT)
 return p.is_file() and not p.is_symlink() and r.as_posix() not in ('KIT.json','SHA256SUMS') and '__pycache__' not in r.parts and p.suffix not in ('.pyc','.swp','.tmp')
files={p.relative_to(ROOT).as_posix():p for p in ROOT.rglob('*') if include(p)}
compact=set()
with zipfile.ZipFile(PREV) as z:
 assert z.testzip() is None
 for n in z.namelist():
  if '/' in n and not n.endswith('/'):
   p=n.split('/',1)[1]
   if p and p not in ('KIT.json','SHA256SUMS'):compact.add(p)
compact.update({'Kru-R258-Engineering-Report.md','compiler/machine/WIDE258.md',
                'tools/development/rebuild_r258.sh','tools/development/package_r258.py',
                'tools/development/r258_retirement_gate.py','compiler/machine/resource_budget_r258.txt'})
compact.update(p for p in files if p.startswith('tests/r258/'))
missing=compact-files.keys()
if missing:raise SystemExit(f'Unresolved compact files: {sorted(missing)[:30]}')

def zi(name,perm):
 z=zipfile.ZipInfo(name,date_time=(2026,11,17,12,0,0));z.create_system=3
 z.external_attr=(stat.S_IFREG|perm)<<16;z.compress_type=zipfile.ZIP_DEFLATED
 return z

def build(scope,items):
 root=f'Kru-R258-{scope}-Kit'
 inv=[]; data={}
 for name in sorted(items):
  p=files[name];payload=p.read_bytes();data[name]=payload
  inv.append({'path':name,'bytes':len(payload),'mode':stat.S_IMODE(p.stat().st_mode),'sha256':hashlib.sha256(payload).hexdigest()})
 obj={'base':'Kru-R257-Native-Working-Kit.zip','version':'R258','date':'2026-11-17',
      'release':'configurable native SSA node and edge graph upper bounds; shared hash profile verification',
      'status':'INCREMENTAL_NATIVE_MIGRATION_LEGACY_RETIREMENT_BLOCKED',
      'scope':scope,'tests':'679 new checks; inherited R242-R257 selected suites including 3200 mutated IR packets',
      'file_count':len(inv),'content_bytes':sum(x['bytes'] for x in inv),'files':inv}
 kit=(json.dumps(obj,separators=(',',':'),ensure_ascii=False)+'\n').encode()
 manifest=(hashlib.sha256(kit).hexdigest()+'  KIT.json\n'+
           ''.join(f"{item['sha256']}  {item['path']}\n" for item in inv)).encode()
 path=OUT/(root+'.zip')
 with zipfile.ZipFile(path,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=9,allowZip64=True) as z:
  z.writestr(zi(root+'/KIT.json',0o644),kit)
  z.writestr(zi(root+'/SHA256SUMS',0o644),manifest)
  for item in inv:z.writestr(zi(root+'/'+item['path'],item['mode']),data[item['path']])
 print(path,'bytes',path.stat().st_size,'hash_entries',len(inv)+1)
 return path
build('Native-Working',files)
build('Compact-Development',compact)
