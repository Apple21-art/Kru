#!/usr/bin/env python3
"""Reproducible, SHA-256-manifested R267 archives from R266 known-good bases.
This is a development packaging script, NOT part of the native compiler.
Provide R266 full and compact ZIPs in the output folder (or use --bases).
"""
from pathlib import Path
import argparse, hashlib, json, stat, zipfile
ROOT=Path(__file__).resolve().parents[2]
p=argparse.ArgumentParser()
p.add_argument('--output',type=Path,default=ROOT.parent)
p.add_argument('--full-base',type=Path,default=None)
p.add_argument('--compact-base',type=Path,default=None)
a=p.parse_args()
OUT=a.output.resolve(); OUT.mkdir(parents=True,exist_ok=True)
FULL=a.full_base or OUT/'Kru-R266-Native-Working-Kit.zip'
COMPACT=a.compact_base or OUT/'Kru-R266-Compact-Development-Kit.zip'

def existing(archive):
    out={}
    with zipfile.ZipFile(archive) as z:
        prefix=z.namelist()[0].split('/')[0]+'/'
        for info in z.infolist():
            if info.is_dir():continue
            name=info.filename
            if not name.startswith(prefix):raise ValueError('mixed archive root')
            rel=name[len(prefix):]
            if not rel or rel.startswith('/') or '..' in Path(rel).parts:raise ValueError('unsafe archive path')
            if rel in ('KIT.json','SHA256SUMS'):continue
            out[rel]=(z.read(info),info.external_attr>>16 & 0o777)
    return out

latest={}
for path in ROOT.rglob('*'):
    if not path.is_file() or path.is_symlink():continue
    rel=path.relative_to(ROOT)
    if '__pycache__' in rel.parts or '.pytest_cache' in rel.parts or rel.suffix in ('.pyc','.tmp','.swp'):continue
    if rel.as_posix() in ('KIT.json','SHA256SUMS'):continue
    latest[rel.as_posix()]=(path.read_bytes(),stat.S_IMODE(path.stat().st_mode))

def zipinfo(name,mode):
    z=zipfile.ZipInfo(name,(2026,11,17,12,0,0))
    z.create_system=3
    z.external_attr=(stat.S_IFREG|mode)<<16
    z.compress_type=zipfile.ZIP_DEFLATED
    return z

def write(scope,base):
    collection=existing(base)
    for name,(data,mode) in latest.items():
        if name in collection:mode=collection[name][1]
        if name in ('kru','kru-wide180') or name.endswith('.elf') or name.endswith('.sh'):mode=0o755
        collection[name]=(data,mode)
    entries=[dict(path=name,bytes=len(data),mode=mode,sha256=hashlib.sha256(data).hexdigest())
             for name,(data,mode) in sorted(collection.items())]
    meta={'version':'R267','scope':scope,'date':'2026-11-17',
          'status':'TESTED_INCREMENTAL_NATIVE_RELEASE_LEGACY_RETIREMENT_BLOCKED',
          'release':'single-scalar-field nominal return ABI, exact nominal type checks, mature backend retained',
          'base':'Kru-R266-'+scope+'-Kit.zip',
          'file_count':len(entries), 'content_bytes':sum(e['bytes'] for e in entries), 'files':entries}
    kit=(json.dumps(meta,ensure_ascii=True,separators=(',',':'))+'\n').encode()
    collection['KIT.json']=(kit,0o644)
    lines=[hashlib.sha256(data).hexdigest()+'  '+name for name,(data,_) in sorted(collection.items())]
    collection['SHA256SUMS']=('\n'.join(lines)+'\n').encode(),0o644
    basename=f'Kru-R267-{scope}-Kit'
    output=OUT/(basename+'.zip')
    with zipfile.ZipFile(output,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=7,allowZip64=True) as archive:
        for name,(data,mode) in sorted(collection.items()):
            archive.writestr(zipinfo(basename+'/'+name,mode),data)
    print(output,'size=',output.stat().st_size,'entries=',len(collection),'SHA=',len(lines))

write('Native-Working',FULL)
write('Compact-Development',COMPACT)
