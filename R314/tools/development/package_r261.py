#!/usr/bin/env python3
"""Reproducible R261 full/compact SHA-pinned archives (development only).
No user/runtime dependency on Python: artifacts contain native assembly binary.
"""
from pathlib import Path
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED
import hashlib,json,stat,os
ROOT=Path(__file__).resolve().parents[2]
DEST=Path('/mnt/data')
COMPACT=ROOT/'tools/development/r261_compact_files.txt'

def sha(data):return hashlib.sha256(data).hexdigest()

def info(name,mode):
    zi=ZipInfo(name,(2026,11,17,12,0,0))
    zi.create_system=3
    zi.external_attr=(stat.S_IFREG|mode)<<16
    zi.compress_type=ZIP_DEFLATED
    return zi

def members():
    out=[]
    for p in ROOT.rglob('*'):
        if not p.is_file() or p.is_symlink():continue
        rel=p.relative_to(ROOT).as_posix()
        if rel in ('KIT.json','SHA256SUMS'):continue
        if any(s in ('__pycache__','.git','.pytest_cache') for s in p.parts) or p.suffix=='.pyc':continue
        out.append(rel)
    return sorted(out)

def produce(compact,full_names):
    names=([n for n in COMPACT.read_text().splitlines() if n and not n.startswith('#')]
           if compact else full_names)
    assert len(names)==len(set(names)),'duplicate member'
    entries={}
    index=[]
    for rel in sorted(names):
        p=ROOT/rel
        if not p.is_file():raise RuntimeError(f'Missing compact file: {rel}')
        data=p.read_bytes();mode=stat.S_IMODE(p.stat().st_mode)
        entries[rel]=(data,mode)
        index.append({'path':rel,'bytes':len(data),'mode':mode,'sha256':sha(data)})
    kit={'release':'R261 seeded native symbol-index hardening and independent buckets',
         'version':'R261','date':'2026-11-17',
         'base':'Kru-R260-Native-Working-Kit.zip',
         'scope':'compact' if compact else 'full',
         'status':'VERIFIED_INCREMENTAL_NATIVE_RELEASE_LEGACY_RETIREMENT_BLOCKED',
         'file_count':len(index),'content_bytes':sum(e['bytes'] for e in index),
         'files':index}
    k=(json.dumps(kit,indent=2,sort_keys=True)+'\n').encode()
    entries['KIT.json']=(k,0o644)
    sums=''.join(sha(data)+'  '+rel+'\n' for rel,(data,_) in sorted(entries.items())).encode()
    entries['SHA256SUMS']=(sums,0o644)
    if not compact:
        (ROOT/'KIT.json').write_bytes(k)
        (ROOT/'SHA256SUMS').write_bytes(sums)
    stem='Kru-R261-Compact-Development-Kit' if compact else 'Kru-R261-Native-Working-Kit'
    target=DEST/(stem+'.zip')
    with ZipFile(target,'w',compression=ZIP_DEFLATED,compresslevel=7,allowZip64=True) as z:
        for rel,(data,mode) in sorted(entries.items()):
            z.writestr(info(stem+'/'+rel,mode),data,compress_type=ZIP_DEFLATED,compresslevel=7)
    with ZipFile(target) as z:
        for rel,(data,mode) in entries.items():
            assert z.read(stem+'/'+rel)==data,('archive mismatch',rel)
    print(target,'files',len(entries),'bytes',target.stat().st_size)
    return target

if __name__=='__main__':
    full_names=members()
    produce(False,full_names)
    produce(True,full_names)
