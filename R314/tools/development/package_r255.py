#!/usr/bin/env python3
"""Release-only reproducible full/compact archive and SHA256 manifest builder.

No Python is shipped in the compiler/runtime path. Archive members are an
explicit pretested snapshot with a canonical deterministic timestamp/order.
"""
import hashlib,json,os,stat,zipfile,sys
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
OUT=Path(sys.argv[1] if len(sys.argv)>1 else '/mnt/data').resolve()
PREVIOUS=OUT/'Kru-R254-Compact-Development-Kit.zip'
OUT.mkdir(parents=True,exist_ok=True)

def include_file(p):
    return (p.is_file() and not p.is_symlink() and p.relative_to(ROOT).as_posix() not in ('KIT.json','SHA256SUMS') and
            p.suffix not in ('.pyc','.tmp') and '__pycache__' not in p.parts and
            p.name not in ('.DS_Store',))
full={p.relative_to(ROOT).as_posix():p for p in ROOT.rglob('*') if include_file(p)}
compact=set()
if not PREVIOUS.exists():raise SystemExit(f'Missing R254 compact baseline {PREVIOUS}')
with zipfile.ZipFile(PREVIOUS) as z:
    for n in z.namelist():
        parts=n.split('/',1)
        if len(parts)==2 and parts[1] and not n.endswith('/'):
            compact.add(parts[1])
compact.discard('KIT.json');compact.discard('SHA256SUMS')
compact.add('Kru-R255-Engineering-Report.md');compact.discard('Kru-R254-Engineering-Report.md')
compact.update({'compiler/machine/WIDE255.md','compiler/machine/resource_budget_r255.txt',
                'tools/development/rebuild_r255.sh','tools/development/package_r255.py',
                'tools/development/r255_retirement_gate.py'})
compact.update(r for r in full if r.startswith('tests/r255/') or r.startswith('benchmarks/r255/'))
# R255's self-contained test harness imports these established fixture sources.
compact.update({'tests/r208/totalorder_cse.kru','tests/r208/fpenv.kru','tests/r218/sqrt_rounding.kru'})
compact.update(r for r in full if r.startswith('tests/r208/ieee_') and r.endswith('.kru'))
missing=sorted(compact-full.keys())
if missing:raise SystemExit('Compact release missing source files '+str(missing[:20]))

def zi(name,mode):
    v=zipfile.ZipInfo(name, date_time=(2026,11,16,12,0,0))
    v.create_system=3
    v.external_attr=(stat.S_IFREG | mode)<<16
    v.compress_type=zipfile.ZIP_DEFLATED
    v.flag_bits=0
    return v

def release(mode,files):
    files=sorted(files)
    root=f'Kru-R255-{mode}-Kit'
    inventory=[];payload={}
    for n in files:
        p=full[n];data=p.read_bytes();payload[n]=data
        inventory.append({'path':n,'bytes':len(data),'mode':stat.S_IMODE(p.stat().st_mode),
                          'sha256':hashlib.sha256(data).hexdigest()})
    kit={'base':'Kru-R254-Native-Working-Kit.zip','date':'2026-11-16','version':'R255',
         'release':'cpu-adaptive-popcnt-bmi1-lzcnt-and-portable-fallback',
         'status':'VERIFIED_INCREMENTAL_MIGRATION_LEGACY_RETIREMENT_BLOCKED',
         'scope':mode,'retirement_audit':'44 selected behaviors pass, 1 nominal aggregate blocked; CPU checks pass but full parity unproven',
         'file_count':len(inventory),'content_bytes':sum(x['bytes'] for x in inventory),
         'files':inventory}
    kit_bytes=(json.dumps(kit,separators=(',',':'),ensure_ascii=False)+'\n').encode()
    manifest=(hashlib.sha256(kit_bytes).hexdigest()+'  KIT.json\n'+
              ''.join(row['sha256']+'  '+row['path']+'\n' for row in inventory)).encode()
    archive=OUT/(root+'.zip')
    with zipfile.ZipFile(archive,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=9,allowZip64=True) as z:
        z.writestr(zi(root+'/KIT.json',0o644),kit_bytes)
        z.writestr(zi(root+'/SHA256SUMS',0o644),manifest)
        for row in inventory:
            z.writestr(zi(root+'/'+row['path'],row['mode']),payload[row['path']])
    print(archive, 'compressed',archive.stat().st_size,'bytes','payload entries',len(inventory),'manifest lines',len(inventory)+1)
release('Native-Working',full.keys())
release('Compact-Development',compact)
