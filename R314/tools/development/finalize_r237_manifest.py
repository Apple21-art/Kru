#!/usr/bin/env python3
"""R237 deterministic integrity inventory; authentic distribution needs a trusted hash."""
import hashlib
import json
import stat
from pathlib import Path

ROOT=Path(__file__).resolve().parents[2]
BASE=Path('/mnt/data/Kru-R236-Native-Working-Kit.zip')


def sha(path):
    h=hashlib.sha256()
    with path.open('rb') as stream:
        for block in iter(lambda:stream.read(1024*1024),b''):h.update(block)
    return h.hexdigest()


def main():
    files=[]
    for file in sorted(ROOT.rglob('*')):
        if not file.is_file() or file.is_symlink():continue
        rel=file.relative_to(ROOT).as_posix()
        if rel in ('KIT.json','SHA256SUMS'):continue
        if any(x in ('__pycache__','.git','.pytest_cache') for x in file.parts) or rel.endswith('.pyc'):continue
        st=file.stat()
        files.append({'path':rel,'bytes':st.st_size,'mode':stat.S_IMODE(st.st_mode),'sha256':sha(file)})
    kit={'release':'R237-native-triple-stage-and-dual-source-SSE2-vectorization',
         'version':'R237','date':'2026-11-16',
         'base':'Kru-R236-Native-Working-Kit.zip',
         'base_archive_sha256':sha(BASE) if BASE.exists() else 'unavailable',
         'status':'TESTED_INCREMENTAL_RELEASE_NOT_GENERAL_SSA_VECTOR_COMPLETE_OR_KRU_1_0',
         'profile':'Assembly-native freestanding Linux x86-64 compiler; verified SSE2 byte-wise AND/XOR/OR three-node expression chains and two-independent-load maps, with guarded scalar fallback',
         'file_count':len(files),'content_bytes':sum(f['bytes'] for f in files),
         'files':files}
    (ROOT/'KIT.json').write_text(json.dumps(kit,indent=2,sort_keys=True)+'\n')
    hashes=[(r['path'],r['sha256']) for r in files]+[('KIT.json',sha(ROOT/'KIT.json'))]
    (ROOT/'SHA256SUMS').write_text(''.join(f'{h}  {rel}\n' for rel,h in sorted(hashes)))
    print(f'R237 integrity inventory: {len(files)} payload files, {len(hashes)} SHA256 checks, {kit["content_bytes"]} payload bytes')

if __name__=='__main__':main()
