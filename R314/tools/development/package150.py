"""Deterministic private R150 checkpoint/release packaging, development only."""
from pathlib import Path
import hashlib,json,zipfile,stat
R=Path(__file__).resolve().parents[2];B=R.parent/'Kru-R149.1';out=R.parent/'Kru-R150-Native-Function-IR.zip'
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
def files(root):
 result=[]
 for p in root.rglob('*'):
  if {'build','__pycache__','.git'}.intersection(p.relative_to(root).parts) or p.name in ['SHA256SUMS','R150_FILE_CHANGES.json'] or p.suffix=='.pyc':continue
  if p.is_symlink():raise ValueError(f'symlink not allowed: {p}')
  if p.is_file():result.append(p)
 return sorted(result)
a={p.relative_to(B).as_posix():sha(p) for p in files(B)};c={p.relative_to(R).as_posix():sha(p) for p in files(R)}
changes=[dict(path=n,before_sha256=a.get(n),after_sha256=c.get(n),status='added' if n not in a else 'removed' if n not in c else 'modified') for n in sorted(set(a)|set(c)) if a.get(n)!=c.get(n)]
(R/'R150_FILE_CHANGES.json').write_text(json.dumps(dict(baseline='R149.1',candidate='R150',baseline_archive_sha256='2476979606a6a6b36a3edf7cc0b207e5ef37ee45810a9a18cccdb7d95ab84c29',changes=changes),indent=2)+'\n')
fs=files(R)+[R/'R150_FILE_CHANGES.json'];fs.sort();(R/'SHA256SUMS').write_text(''.join(sha(p)+'  '+p.relative_to(R).as_posix()+'\n' for p in fs))
with zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED,compresslevel=9) as z:
 for p in fs+[R/'SHA256SUMS']:
  info=zipfile.ZipInfo(R.name+'/'+p.relative_to(R).as_posix(),date_time=(2026,11,6,0,0,0));info.create_system=3;info.external_attr=(stat.S_IFREG|(p.stat().st_mode&0o777))<<16;z.writestr(info,p.read_bytes(),compress_type=zipfile.ZIP_DEFLATED,compresslevel=9)
with zipfile.ZipFile(out) as z:
 assert z.testzip() is None
 for line in z.read(R.name+'/SHA256SUMS').decode().splitlines():
  h,n=line.split(None,1);assert hashlib.sha256(z.read(R.name+'/'+n)).hexdigest()==h
v=dict(archive=str(out),bytes=out.stat().st_size,sha256=sha(out),manifest_entries=len(fs),zip_members=len(fs)+1);(R.parent/'R150-package-identity.json').write_text(json.dumps(v,indent=2)+'\n');print(json.dumps(v))
