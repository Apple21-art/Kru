#!/usr/bin/env python3
"""Development-only reproducible KIT.json/SHA256SUMS refresh for R169.1.

Run after changing source/images/tests; this does not sign anything.
"""
from pathlib import Path
import hashlib
import json
import os
import stat

ROOT=Path(__file__).resolve().parents[2]
BASE_MANIFEST_SHA256='3efced43c53c4d795e049976bfe76fcc418f65ac530a53969861193b765cde95'


def sha(path: Path) -> str:
    h=hashlib.sha256()
    with path.open('rb') as fd:
        for chunk in iter(lambda: fd.read(1<<20),b''):
            h.update(chunk)
    return h.hexdigest()


def entries(skip=()):
    for current, directories, files in os.walk(ROOT, followlinks=False):
        directories[:]=sorted(d for d in directories if d not in ('build','__pycache__','.git'))
        for name in sorted(files):
            path=Path(current)/name
            rel=path.relative_to(ROOT).as_posix()
            if rel in skip:
                continue
            if path.is_symlink() or not path.is_file():
                raise RuntimeError(f'Unsafe file in release tree: {rel}')
            yield rel,path


def main():
    rows=[]
    for rel,path in entries(('KIT.json','SHA256SUMS')):
        rows.append(dict(path=rel,bytes=path.stat().st_size,
                         sha256=sha(path),mode=stat.S_IMODE(path.stat().st_mode)))
    rows.sort(key=lambda item: item['path'])
    meta={
        'release':'R169.1-targeted-patch',
        'profile':'private-working-kit-targeted-patch',
        'date':'2026-11-12',
        'status':'33 targeted tests pass; additional R169 regressions pass; open items documented',
        'base':'Kru-R169-Working-Kit(1).zip',
        'base_manifest_sha256':BASE_MANIFEST_SHA256,
        'content_bytes':sum(row['bytes'] for row in rows),
        'files':rows,
    }
    (ROOT/'KIT.json').write_text(json.dumps(meta,indent=2,ensure_ascii=False)+'\n')
    manifest=[]
    for rel,path in entries(('SHA256SUMS',)):
        manifest.append(f'{sha(path)}  {rel}')
    (ROOT/'SHA256SUMS').write_text('\n'.join(manifest)+'\n')
    print(f'Refreshed {len(rows)} KIT entries and {len(manifest)} manifest records')

if __name__=='__main__': main()
