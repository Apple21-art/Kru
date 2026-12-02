#!/usr/bin/env python3
"""Deterministic R173 development packager; no production compiler dependency.

Run after all pinned stage/native tests. Regenerates the local manifest, checks
bytes/modes after ZIP serialization, and never includes build or __pycache__.
"""
from hashlib import sha256
from pathlib import Path
from zipfile import ZipFile,ZipInfo,ZIP_DEFLATED
import json, stat, sys
ROOT=Path(__file__).resolve().parents[2]
BASE_MANIFEST_HASH='6239c5b7d1a47647aa869b44770ce77dfe52bc421ac76ae05ccfd6fa2ab117a5'
STAMP=(2026,11,12,12,0,0)
PREFIX='Kru-R173-Experimental/'

def main():
    output=Path(sys.argv[1]) if len(sys.argv)>1 else ROOT.parent/'Kru-R173-Experimental-Working-Kit.zip'
    files={}
    for f in sorted(ROOT.rglob('*')):
        rel=f.relative_to(ROOT)
        if not f.is_file() or f.is_symlink() or 'build' in rel.parts:
            continue
        if any(x.startswith('.') or x=='__pycache__' for x in rel.parts):continue
        if f.suffix in ('.so','.pyc'):continue
        relpath=rel.as_posix()
        if relpath in ('KIT.json','SHA256SUMS'):continue
        files[relpath]=(f.read_bytes(),stat.S_IMODE(f.stat().st_mode))
    rows=[{'path':name,'bytes':len(data),'sha256':sha256(data).hexdigest(),'mode':mode}
          for name,(data,mode) in sorted(files.items())]
    base=BASE_MANIFEST_HASH
    kit={'release':'R173-experimental','date':'2026-11-12',
         'profile':'Linux-x86-64 first-party native experimental working kit',
         'status':'TESTED_SOURCE_RANGE_FOR_NOT_FULL_LANGUAGE',
         'base':'Kru-R172-Experimental-Working-Kit.zip',
         'base_manifest_sha256':base,
         'content_bytes':sum(r['bytes'] for r in rows),'files':rows}
    files['KIT.json']=((json.dumps(kit,indent=2)+'\n').encode(),0o644)
    sums=''.join(sha256(data).hexdigest()+'  '+name+'\n'
                 for name,(data,mode) in sorted(files.items()))
    files['SHA256SUMS']=(sums.encode(),0o644)
    # Materialize manifests in the working source tree, not only in ZIP.
    for name in ('KIT.json','SHA256SUMS'):
        (ROOT/name).write_bytes(files[name][0])
    output.parent.mkdir(parents=True,exist_ok=True)
    with ZipFile(output,'w',ZIP_DEFLATED,compresslevel=9) as z:
        for name,(data,mode) in sorted(files.items()):
            entry=ZipInfo(PREFIX+name,STAMP)
            entry.create_system=3
            entry.external_attr=(stat.S_IFREG|mode)<<16
            z.writestr(entry,data,compress_type=ZIP_DEFLATED,compresslevel=9)
    with ZipFile(output) as z:
        assert z.testzip() is None
        for name,(data,mode) in sorted(files.items()):
            entry=z.getinfo(PREFIX+name)
            assert z.read(entry)==data and stat.S_IMODE(entry.external_attr>>16)==mode,name
    print(json.dumps({'release':'R173-experimental','archive':str(output),
                      'archive_bytes':output.stat().st_size,'entries':len(files),
                      'manifest_entries':len(files)-1,
                      'sha256':sha256(output.read_bytes()).hexdigest()},indent=2))

if __name__=='__main__':main()
