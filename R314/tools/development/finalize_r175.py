#!/usr/bin/env python3
"""Offline R175 release manifest. This is integrity metadata, NOT signing."""
from pathlib import Path
import hashlib
import json
import os
import stat
ROOT=Path(__file__).resolve().parents[2]
EXCLUDE={'KIT.json','SHA256SUMS'}

def sha(path):
    h=hashlib.sha256()
    with path.open('rb') as file:
        for chunk in iter(lambda:file.read(1024*1024),b''):
            h.update(chunk)
    return h.hexdigest()

def contents():
    for folder,dirs,names in os.walk(ROOT,followlinks=False):
        dirs[:]=sorted(x for x in dirs if x not in ('.git','build','__pycache__'))
        for name in sorted(names):
            p=Path(folder)/name
            rel=p.relative_to(ROOT).as_posix()
            if rel in EXCLUDE:continue
            if p.is_symlink() or not p.is_file():raise RuntimeError('unexpected file '+rel)
            yield rel,p

def main():
    records=[{'path':name,'bytes':file.stat().st_size,'sha256':sha(file),
              'mode':stat.S_IMODE(file.stat().st_mode)}
             for name,file in contents()]
    records.sort(key=lambda entry:entry['path'])
    baseline=Path('/mnt/data/kru_r174_release_check/Kru-R174-Experimental/SHA256SUMS')
    obj={'release':'R175-experimental','date':'2026-11-12',
         'profile':'Linux-x86-64 first-party native experimental working kit',
         'status':'VERIFIED_SSA_REPLAY_CORRECTION_AND_BOUNDED_I64_U64_FOLDS_NOT_WIDE_IR',
         'base':'Kru-R174-Experimental-Working-Kit.zip',
         'base_manifest_sha256':sha(baseline) if baseline.is_file() else None,
         'content_bytes':sum(r['bytes'] for r in records),'files':records}
    (ROOT/'KIT.json').write_text(json.dumps(obj,indent=2)+'\n')
    paths=[(name,sha(file)) for name,file in contents()]
    paths.append(('KIT.json',sha(ROOT/'KIT.json')))
    paths.sort()
    (ROOT/'SHA256SUMS').write_text(''.join(f'{digest}  {name}\n' for name,digest in paths))
    print('R175',len(records),'manifest files;',len(paths),'SHA256SUMS lines')
if __name__=='__main__':main()
