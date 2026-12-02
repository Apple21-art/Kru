#!/usr/bin/env python3
"""Deterministic R176 verification-kit packager (does not modify native images)."""
from hashlib import sha256
from pathlib import Path
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED
import json
import stat
import sys

ROOT=Path(__file__).resolve().parents[2]
BASE=ROOT.parent/'Kru-R175-Experimental-Working-Kit.zip'
STAMP=(2026,11,12,12,0,0)
PREFIX='Kru-R176-Experimental/'


def main():
    out=Path(sys.argv[1]) if len(sys.argv)>1 else ROOT.parent/'Kru-R176-Verification-Working-Kit.zip'
    files={}
    for p in sorted(ROOT.rglob('*')):
        rel=p.relative_to(ROOT)
        if not p.is_file() or p.is_symlink():continue
        if any(x in {'build','__pycache__','.git','.pytest_cache'} or x.startswith('.') for x in rel.parts):continue
        if p.suffix in {'.pyc','.so'}:continue
        name=rel.as_posix()
        if name in {'KIT.json','SHA256SUMS'}:continue
        files[name]=(p.read_bytes(),stat.S_IMODE(p.stat().st_mode))
    rows=[{'path':name,'bytes':len(blob),'sha256':sha256(blob).hexdigest(),'mode':mode}
          for name,(blob,mode) in sorted(files.items())]
    baseline=sha256(BASE.read_bytes()).hexdigest() if BASE.exists() else None
    kit={'release':'R176-experimental-verification','date':'2026-11-12',
         'profile':'Linux-x86-64 native first-party compiler with dev-only verifier',
         'status':'VERIFIED_MACHINE_SEMANTICS_GATE_PRODUCTION_COMPILER_UNCHANGED',
         'base':'Kru-R175-Experimental-Working-Kit.zip',
         'base_archive_sha256':baseline,
         'content_bytes':sum(r['bytes'] for r in rows),'files':rows}
    files['KIT.json']=((json.dumps(kit,indent=2)+'\n').encode(),0o644)
    manifest=''.join(sha256(blob).hexdigest()+'  '+name+'\n' for name,(blob,_) in sorted(files.items()))
    files['SHA256SUMS']=(manifest.encode(),0o644)
    for name in ('KIT.json','SHA256SUMS'):(ROOT/name).write_bytes(files[name][0])
    out.parent.mkdir(parents=True,exist_ok=True)
    with ZipFile(out,'w',ZIP_DEFLATED,compresslevel=9) as zipfile:
        for name,(blob,mode) in sorted(files.items()):
            item=ZipInfo(PREFIX+name,STAMP)
            item.create_system=3
            item.external_attr=(stat.S_IFREG|mode)<<16
            zipfile.writestr(item,blob,compress_type=ZIP_DEFLATED,compresslevel=9)
    with ZipFile(out) as zipfile:
        assert zipfile.testzip() is None
        for name,(blob,mode) in files.items():
            item=zipfile.getinfo(PREFIX+name)
            assert zipfile.read(item)==blob
            assert stat.S_IMODE(item.external_attr>>16)==mode
    print(json.dumps({'file':str(out),'bytes':out.stat().st_size,
        'sha256':sha256(out.read_bytes()).hexdigest(),
        'zip_entries':len(files),'manifest_entries':len(files)-1},indent=2))


if __name__=='__main__':main()
