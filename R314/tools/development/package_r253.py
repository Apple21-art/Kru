#!/usr/bin/env python3
"""Deterministic, self-manifested full and compact Kru R253 working kits.

Python is solely a host-side packaging tool; the compiler/runtime are native.
Usage: python3 tools/development/package_r253.py [--compact] [output.zip]
"""
from pathlib import Path
from datetime import date
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED
import hashlib, json, stat, sys, re

ROOT=Path(__file__).resolve().parents[2]
compact='--compact' in sys.argv
args=[s for s in sys.argv[1:] if s!='--compact']
if len(args)>1:
    sys.exit('usage: package_r253.py [--compact] [output.zip]')
name='Kru-R253-Compact-Development-Kit' if compact else 'Kru-R253-Native-Working-Kit'
OUTPUT=Path(args[0]).resolve() if args else ROOT.parent/(name+'.zip')

CORE={'compiler','tools','runtime','stdlib','include','requirements','examples','build'}
RECENT_TESTS={f'r{i}' for i in range(242,254)}
ROOT_FILES={'VERSION','README.md','KRU.md','kru','kru-wide180',
            'Kru-R253-Engineering-Report.md'}

def allowed(path):
    parts=path.parts
    if any(x in ('__pycache__','.git','.pytest_cache') for x in parts):return False
    if path.suffix in ('.pyc','.pyo'):return False
    if path.name in ('KIT.json','SHA256SUMS') and len(parts)==1:return False
    if not compact:return True
    if len(parts)==1:return path.name in ROOT_FILES
    if parts[0] in CORE:return True
    if parts[0]=='benchmarks':return len(parts)>=2 and parts[1]=='r253'
    if parts[0]=='tests':
        return (len(parts)>=2 and parts[1] in RECENT_TESTS or
                parts[:3]==('tests','r220','r219-reference') or
                len(parts)==2 and parts[1]=='r236_allocator_compat.py')
    return False

def sha(data):return hashlib.sha256(data).hexdigest()
entries=[]
for p in sorted(ROOT.rglob('*')):
    if p.is_symlink():
        raise ValueError('symlink forbidden in release: '+str(p))
    if not p.is_file():continue
    relative=p.relative_to(ROOT)
    if not allowed(relative):continue
    data=p.read_bytes()
    entries.append({'path':relative.as_posix(),'bytes':len(data),
                    'mode':stat.S_IMODE(p.stat().st_mode),'sha256':sha(data)})
metadata={
    'base':'Kru-R252-Native-Working-Kit.zip',
    'date':'2026-11-16',
    'version':'R253',
    'release':'ssa-identity-memo-performance-and-adversarial-hardening',
    'status':'VERIFIED_INCREMENTAL_MIGRATION_LEGACY_RETIREMENT_BLOCKED',
    'scope':('Compact compiler development kit, native compiler+sources+runtime+tools'
             ' and tests R242-R253; historical evidence deliberately omitted'
             if compact else
             'Complete R251-derived working kit including inherited evidence,'
             ' source, runtime, tests, strict wide backend and mature compiler'),
    'retirement_audit':'31 selected source cases pass, 2 valid mature-language samples block wide lowering; full parity not established',
    'file_count':len(entries),
    'content_bytes':sum(e['bytes'] for e in entries),
    'files':entries,
}
manifest=(json.dumps(metadata,separators=(',',':'),ensure_ascii=True)+'\n').encode()
checks=''.join(f'{digest}  {name}\n' for digest,name in
               [(sha(manifest),'KIT.json')]+[(e['sha256'],e['path']) for e in entries]).encode()
if not compact:
    (ROOT/'KIT.json').write_bytes(manifest)
    (ROOT/'SHA256SUMS').write_bytes(checks)
OUTPUT.parent.mkdir(parents=True,exist_ok=True)
with ZipFile(OUTPUT,'w',ZIP_DEFLATED,compresslevel=8,allowZip64=True) as z:
    for relative,data,mode in [
        ('KIT.json',manifest,0o644),('SHA256SUMS',checks,0o644)]+[
        (e['path'],(ROOT/e['path']).read_bytes(),e['mode']) for e in entries]:
        info=ZipInfo(name+'/'+relative,date_time=(2026,11,16,12,0,0))
        info.create_system=3
        info.external_attr=(stat.S_IFREG|mode)<<16
        info.compress_type=ZIP_DEFLATED
        z.writestr(info,data,compress_type=ZIP_DEFLATED,compresslevel=8)
print(f'{OUTPUT}: {len(entries)} hashed contents, {sum(e["bytes"] for e in entries)} uncompressed content bytes, {OUTPUT.stat().st_size} ZIP bytes')
