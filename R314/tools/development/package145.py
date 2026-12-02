#!/usr/bin/env python3
"""Private archive creation, excluding generated build/cache directories."""
from pathlib import Path
import hashlib,json,zipfile
ROOT=Path(__file__).resolve().parents[2];BASE=ROOT.with_name('Kru-R144')
OUT=ROOT.parent/'Kru-R145-Phase-Reused-Multiplication.zip'
def files(root):
 return sorted(p for p in root.rglob('*') if p.is_file() and
               not {'build','__pycache__','.git'}.intersection(p.relative_to(root).parts)
               and p.suffix!='.pyc' and p.name!='SHA256SUMS')
def digest(p):return hashlib.sha256(p.read_bytes()).hexdigest()
before={str(p.relative_to(BASE)):digest(p) for p in files(BASE)} if BASE.exists() else {}
after={str(p.relative_to(ROOT)):digest(p) for p in files(ROOT) if p.name!='R145_FILE_CHANGES.json'}
changes=[dict(path=p,before_sha256=before.get(p),after_sha256=h,status='added' if p not in before else 'modified')
         for p,h in after.items() if before.get(p)!=h]
(ROOT/'R145_FILE_CHANGES.json').write_text(json.dumps(dict(baseline='R144',candidate='R145',changes=changes),indent=2)+'\n')
paths=files(ROOT)
(ROOT/'SHA256SUMS').write_text(''.join(digest(p)+'  '+str(p.relative_to(ROOT))+'\n' for p in paths))
with zipfile.ZipFile(OUT,'w',zipfile.ZIP_DEFLATED,compresslevel=9) as z:
 for p in [*paths,ROOT/'SHA256SUMS']:z.write(p,str(Path(ROOT.name)/p.relative_to(ROOT)))
with zipfile.ZipFile(OUT) as z:
 assert z.testzip() is None
 for line in z.read(ROOT.name+'/SHA256SUMS').decode().splitlines():
  h,p=line.split(None,1);assert hashlib.sha256(z.read(ROOT.name+'/'+p)).hexdigest()==h
print(json.dumps(dict(archive=str(OUT),bytes=OUT.stat().st_size,sha256=digest(OUT),files=len(paths)+1,manifest_entries=len(paths)),indent=2))
