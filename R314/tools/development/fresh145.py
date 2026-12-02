#!/usr/bin/env python3
"""Actual archive extraction and normal native reconstruction qualification."""
from pathlib import Path
import hashlib,json,os,subprocess,zipfile
ROOT=Path(__file__).resolve().parents[2];DEST=ROOT.parent/'r145-fresh'
ARCHIVE=ROOT.parent/'Kru-R145-Phase-Reused-Multiplication.zip'
assert not DEST.exists(),'Choose a fresh destination; do not overwrite a prior check'
DEST.mkdir()
with zipfile.ZipFile(ARCHIVE) as z:
 assert z.testzip() is None;z.extractall(DEST)
 for entry in z.infolist():
  p=DEST/entry.filename;mode=entry.external_attr>>16
  if p.is_file():p.chmod(mode&0o777)
fresh=DEST/ROOT.name;count=0
for line in (fresh/'SHA256SUMS').read_text().splitlines():
 h,p=line.split(None,1);assert hashlib.sha256((fresh/p).read_bytes()).hexdigest()==h;count+=1
commands=[['./kru','native-bootstrap'],['bash','tests/r145/run.sh'],
          ['bash','tests/unified37/no_host_tools.sh'],['python3','tools/development/check_runtime140.py']]
for i,cmd in enumerate(commands):
 with (ROOT/f'evidence/r145/fresh-{i}.log').open('w') as log:subprocess.run(cmd,cwd=fresh,check=True,stdout=log,stderr=subprocess.STDOUT,env=os.environ.copy())
critical=['runtime/math52/toom52.c','runtime/math52/eval145.S','runtime/math52/kru_mp52.S','runtime/bigint53/kru_bigint53.S','runtime/objects.tsv','kru','compiler/prebuilt/kru-image-only141.elf']
identities={}
for p in critical:
 a=(fresh/p).read_bytes();assert a==(ROOT/p).read_bytes();identities[p]=hashlib.sha256(a).hexdigest()
result=dict(status='PASS',crc_and_manifest=True,manifest_entries=count,commands=commands,critical_files=identities,
            scope='fresh archive extraction, new guards/oracles, no-host bootstrap/runtime/link path, source-to-pinned reproduction; not full-suite repeat')
(ROOT/'evidence/r145/fresh-extraction.json').write_text(json.dumps(result,indent=2)+'\n')
print(json.dumps(result,indent=2))
