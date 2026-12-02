#!/usr/bin/env python3
"""Reproducible full/compact Kru R265 archives. Host packaging tool only.

Only relative files in this verified tree enter the ZIP; existing manifests are
excluded and regenerated. Compact contents are frozen to an included list so
packaging does not depend on having an older release archive next to the tree.
"""
import hashlib,json,stat,sys,zipfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
OUT=Path(sys.argv[1] if len(sys.argv)>1 else '/mnt/data').resolve()
OUT.mkdir(parents=True,exist_ok=True)
VERSION='R265'

def include(p):
    if not p.is_file() or p.is_symlink():return False
    rel=p.relative_to(ROOT)
    if rel.as_posix() in ('KIT.json','SHA256SUMS'):return False
    if '__pycache__' in rel.parts or '.pytest_cache' in rel.parts:return False
    if p.suffix in ('.pyc','.tmp','.swp'):return False
    return True

full={p.relative_to(ROOT).as_posix():p for p in ROOT.rglob('*') if include(p)}
compact=set()
for line in (ROOT/'tools/development/r265_compact_contents.txt').read_text().splitlines():
    line=line.strip()
    if line and not line.startswith('#'):
        if line.startswith('/') or '..' in Path(line).parts:
            raise SystemExit(f'Unsafe compact path: {line}')
        compact.add(line)
missing=compact-full.keys()
if missing:raise SystemExit(f'Missing compact files: {sorted(missing)[:20]}')

def zipinfo(name,mode):
    z=zipfile.ZipInfo(name,date_time=(2026,11,17,12,0,0))
    z.create_system=3
    z.external_attr=(stat.S_IFREG | mode)<<16
    z.compress_type=zipfile.ZIP_DEFLATED
    return z

def pack(scope,names):
    basename=f'Kru-{VERSION}-{scope}-Kit'
    contents=[]
    for n in sorted(names):
        p=full[n];v=p.read_bytes()
        contents.append((n,v,stat.S_IMODE(p.stat().st_mode),hashlib.sha256(v).hexdigest()))
    kit={'version':VERSION,'scope':scope,'date':'2026-11-17',
         'status':'VERIFIED_INCREMENTAL_NATIVE_RELEASE_LEGACY_RETIREMENT_BLOCKED',
         'release':'bounded flat nominal aggregates through strict SSA; legacy backend preserved',
         'base':'Kru-R264-Native-Working-Kit.zip',
         'file_count':len(contents),
         'content_bytes':sum(len(v) for _,v,_,_ in contents),
         'files':[{'path':n,'bytes':len(v),'mode':mode,'sha256':sha} for n,v,mode,sha in contents]}
    kit_bytes=(json.dumps(kit,ensure_ascii=False,separators=(',',':'))+'\n').encode()
    hashes=(hashlib.sha256(kit_bytes).hexdigest()+'  KIT.json\n'+
            ''.join(f'{sha}  {n}\n' for n,_,_,sha in contents)).encode()
    path=OUT/(basename+'.zip')
    with zipfile.ZipFile(path,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=9,allowZip64=True) as z:
        z.writestr(zipinfo(basename+'/KIT.json',0o644),kit_bytes)
        z.writestr(zipinfo(basename+'/SHA256SUMS',0o644),hashes)
        for n,v,mode,_ in contents:
            z.writestr(zipinfo(basename+'/'+n,mode),v)
    print(str(path),path.stat().st_size,'bytes;',len(contents)+1,'SHA256 entries')
    return path

pack('Native-Working',full.keys())
pack('Compact-Development',compact)
