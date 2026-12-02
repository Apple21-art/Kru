#!/usr/bin/env python3
"""Offline R170 package metadata and checksum regeneration (no signing).

Run AFTER native images, runtime family pins and docs are final.
The exact metadata bytes, including KIT.json, are themselves SHA-pinned.
"""
from pathlib import Path
import hashlib
import json
import os
import stat
ROOT=Path(__file__).resolve().parents[2]
BASE_MANIFEST_SHA256='0fd2769802585457f2290de99e49f321f7aa65ce8b4e5b31f35a9f0e743733c0'

def sha(path):
    h=hashlib.sha256()
    with path.open('rb') as f:
        for part in iter(lambda:f.read(1<<20),b''):h.update(part)
    return h.hexdigest()

def walk(exclude=()):
    for path, dirs, names in os.walk(ROOT,followlinks=False):
        dirs[:]=sorted(d for d in dirs if d not in ('build','__pycache__','.git'))
        for name in sorted(names):
            p=Path(path)/name
            rel=p.relative_to(ROOT).as_posix()
            if rel in exclude:continue
            if p.is_symlink() or not p.is_file():raise ValueError('unexpected path '+rel)
            yield rel,p

def main():
    rows=[]
    for rel,p in walk(('KIT.json','SHA256SUMS')):
        rows.append(dict(path=rel,bytes=p.stat().st_size,sha256=sha(p),mode=stat.S_IMODE(p.stat().st_mode)))
    rows.sort(key=lambda r:r['path'])
    meta=dict(release='R170-experimental',date='2026-11-12',
              profile='Linux-x86-64 first-party native working kit',
              status='source ABI and depth expansion; 12 optional freestanding native APIs; unchanged deep IR limits',
              base='Kru-R169.1-Patched-Working-Kit.zip',base_manifest_sha256=BASE_MANIFEST_SHA256,
              content_bytes=sum(row['bytes'] for row in rows),files=rows)
    (ROOT/'KIT.json').write_text(json.dumps(meta,indent=2)+'\n')
    content='\n'.join(sha(p)+'  '+rel for rel,p in walk(('SHA256SUMS',)))+'\n'
    (ROOT/'SHA256SUMS').write_text(content)
    print('R170 pinned',len(rows),'files; manifest lines',len(content.splitlines()))
if __name__=='__main__':main()
