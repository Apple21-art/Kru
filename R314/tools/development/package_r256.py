#!/usr/bin/env python3
"""Generate reproducible R256 full/compact ZIPs from R255 + verified overlay.

Pure development/release tooling; Kru's native compiler/runtime do not use Python.
"""
import hashlib,json,stat,sys,zipfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
OUT=Path(sys.argv[1] if len(sys.argv)>1 else '/mnt/data').resolve()
PREV=OUT/'Kru-R255-Native-Working-Kit.zip'
PREVC=OUT/'Kru-R255-Compact-Development-Kit.zip'
OUT.mkdir(parents=True,exist_ok=True)

def prior(path):
    if not path.is_file():raise SystemExit(f'R255 baseline archive missing: {path}')
    with zipfile.ZipFile(path) as z:
        if z.testzip():raise SystemExit(f'Corrupt baseline archive: {path}')
        root=z.namelist()[0].split('/')[0]+'/'
        return {n[len(root):]:(z.read(n), (z.getinfo(n).external_attr >> 16)&0o777)
                for n in z.namelist() if n.startswith(root) and
                not n.endswith('/') and n[len(root):] not in ('KIT.json','SHA256SUMS')}

full=prior(PREV)
compact=prior(PREVC)
overlay={}
for p in ROOT.rglob('*'):
    if not p.is_file() or p.is_symlink():continue
    r=p.relative_to(ROOT)
    if '__pycache__' in r.parts or p.suffix in ('.pyc','.tmp','.swp'):continue
    if r.as_posix() in ('KIT.json','SHA256SUMS'):continue
    overlay[r.as_posix()]=(p.read_bytes(),stat.S_IMODE(p.stat().st_mode))
full.update(overlay)
compact.update(overlay)

def build(mode,payload):
    root=f'Kru-R256-{mode}-Kit'
    inventory=[]
    for name in sorted(payload):
        data,perm=payload[name]
        inventory.append({'path':name,'bytes':len(data),'mode':perm,
                          'sha256':hashlib.sha256(data).hexdigest()})
    metadata={'base':'Kru-R255-Native-Working-Kit.zip','date':'2026-11-17','version':'R256',
              'release':'OS-safe AVX2 AVX512F ERMS bulk fill copy checked vector tails',
              'status':'INCREMENTAL_NATIVE_MIGRATION_RETIREMENT_BLOCKED','scope':mode,
              'checks':'R256 811 checks; R255 1020; inherited R242-R254; retirement gate RED',
              'file_count':len(inventory),'content_bytes':sum(x['bytes'] for x in inventory),'files':inventory}
    kit=(json.dumps(metadata,ensure_ascii=False,separators=(',',':'))+'\n').encode()
    manifest=(hashlib.sha256(kit).hexdigest()+'  KIT.json\n'+
              ''.join(f"{x['sha256']}  {x['path']}\n" for x in inventory)).encode()
    path=OUT/(root+'.zip')
    def zipinfo(n,perm):
        v=zipfile.ZipInfo(root+'/'+n,date_time=(2026,11,17,12,0,0))
        v.create_system=3;v.external_attr=(stat.S_IFREG|perm)<<16
        v.compress_type=zipfile.ZIP_DEFLATED;v.flag_bits=0
        return v
    with zipfile.ZipFile(path,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=9,allowZip64=True) as z:
        z.writestr(zipinfo('KIT.json',0o644),kit)
        z.writestr(zipinfo('SHA256SUMS',0o644),manifest)
        for x in inventory:
            name=x['path'];data,perm=payload[name]
            z.writestr(zipinfo(name,perm),data)
    print(path,'compressed_bytes',path.stat().st_size,'SHA256_items',len(inventory)+1,flush=True)
    return path

build('Native-Working',full)
build('Compact-Development',compact)
