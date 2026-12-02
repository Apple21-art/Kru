from pathlib import Path
import hashlib,json,zipfile
R=Path(__file__).resolve().parents[2];out=R.parent/'Kru-R149.1-Hardened-Bridge.zip';B=R.parent/'r149-inspect/Kru-R149'
def files(r):return sorted(p for p in r.rglob('*') if p.is_file() and not {'build','__pycache__','.git'}.intersection(p.relative_to(r).parts) and p.name!='SHA256SUMS' and p.suffix!='.pyc')
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest();old={p.relative_to(B).as_posix():sha(p) for p in files(B)};changes=[]
for p in files(R):
 n=p.relative_to(R).as_posix()
 if n=='R149.1_FILE_CHANGES.json':continue
 h=sha(p)
 if old.get(n)!=h:changes.append(dict(path=n,before_sha256=old.get(n),after_sha256=h,status='modified' if n in old else 'added'))
(R/'R149.1_FILE_CHANGES.json').write_text(json.dumps(dict(baseline_archive_sha256='00b89105fbd1d64f6c24639bad471ac228483df1aa76764ecbe5f4908f18314d',changes=changes),indent=2)+'\n');fs=files(R)
(R/'SHA256SUMS').write_text(''.join(sha(p)+'  '+p.relative_to(R).as_posix()+'\n' for p in fs))
with zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED,compresslevel=9) as z:
 for p in fs+[R/'SHA256SUMS']:z.write(p,R.name+'/'+p.relative_to(R).as_posix())
with zipfile.ZipFile(out) as z:
 assert z.testzip() is None
 for line in z.read(R.name+'/SHA256SUMS').decode().splitlines():
  h,n=line.split(None,1);assert hashlib.sha256(z.read(R.name+'/'+n)).hexdigest()==h
print(json.dumps(dict(archive=str(out),bytes=out.stat().st_size,sha256=sha(out),manifest_entries=len(fs))))
