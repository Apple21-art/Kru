from pathlib import Path
import zipfile,hashlib,json
R=Path(__file__).resolve().parents[2];out=R.parent/'Kru-R147-Exact-Packing-and-Root-Tiles.zip'
fs=sorted(p for p in R.rglob('*') if p.is_file() and not any(x in p.relative_to(R).parts for x in ['build','__pycache__','.git']) and p.name!='SHA256SUMS')
(R/'SHA256SUMS').write_text(''.join(hashlib.sha256(p.read_bytes()).hexdigest()+'  '+p.relative_to(R).as_posix()+'\n' for p in fs))
with zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED,compresslevel=9) as z:
 for p in fs+[R/'SHA256SUMS']:z.write(p,'Kru-R147/'+p.relative_to(R).as_posix())
with zipfile.ZipFile(out) as z:assert z.testzip() is None
v=dict(bytes=out.stat().st_size,sha256=hashlib.sha256(out.read_bytes()).hexdigest(),manifest_entries=len(fs),zip_members=len(fs)+1)
(R.parent/'R147-package-identity.json').write_text(json.dumps(v,indent=2)+'\n');print(v)
