#!/usr/bin/env python3
"""Deterministic development-only R235 file inventory and integrity list.

The manifest is locally self-consistent, not cryptographically authenticated
without a trusted external archive digest/signature.
"""
import hashlib,json,stat
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
BASE=Path('/mnt/data/Kru-R234-Native-Working-Kit.zip')
def digest(path):
    h=hashlib.sha256()
    with path.open('rb') as stream:
        for block in iter(lambda:stream.read(1024*1024),b''):h.update(block)
    return h.hexdigest()
def main():
    records=[]
    for file in sorted(ROOT.rglob('*')):
        if not file.is_file() or file.is_symlink():
            continue
        rel=file.relative_to(ROOT).as_posix()
        if rel in ('KIT.json','SHA256SUMS'): continue
        if any(s in ('__pycache__','.git','.pytest_cache') for s in file.parts) or rel.endswith('.pyc'):
            continue
        st=file.stat()
        records.append({'path':rel,'bytes':st.st_size,'mode':stat.S_IMODE(st.st_mode),
                        'sha256':digest(file)})
    kit={
        'release':'R235-native-cost-aware-loop-optimizer',
        'version':'R235','date':'2026-11-16',
        'base':'Kru-R234-Native-Working-Kit.zip',
        'base_archive_sha256':digest(BASE) if BASE.exists() else 'unavailable',
        'status':'TESTED_INCREMENTAL_COMPILER_NOT_COMPLETE_KRU_1_0',
        'profile':'Assembly-native freestanding Linux x86-64 compiler; guarded SSE2; hybrid constant-bound cost proof; spill-budgeted cloning; native SSA and ABI verification',
        'file_count':len(records),'content_bytes':sum(row['bytes'] for row in records),
        'files':records,
    }
    (ROOT/'KIT.json').write_text(json.dumps(kit,indent=2,sort_keys=True)+'\n')
    lines=[(row['path'],row['sha256']) for row in records]
    lines.append(('KIT.json',digest(ROOT/'KIT.json')))
    (ROOT/'SHA256SUMS').write_text(''.join(f'{h}  {path}\n' for path,h in sorted(lines)))
    print('R235 manifest:',len(records),'payload files;',len(lines),'integrity entries;',
          kit['content_bytes'],'payload bytes')
if __name__=='__main__':main()
