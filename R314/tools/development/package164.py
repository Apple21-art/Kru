#!/usr/bin/env python3
"""Deterministic private working kit, source delta and recovery checkpoint."""
from pathlib import Path
from zipfile import ZipFile,ZipInfo,ZIP_DEFLATED
import argparse,hashlib,json,stat
R=Path(__file__).resolve().parents[2];W=R.parents[1];B=R.parent/'Kru-R163-Baseline'
sha=lambda b:hashlib.sha256(b).hexdigest()
def files():
 rows={}
 for p in sorted(R.rglob('*')):
  rel=p.relative_to(R)
  if not p.is_file() or {'build','__pycache__','.git','.pytest_cache'}.intersection(rel.parts) or p.name.startswith('.') or p.suffix in {'.pyc','.so'} or rel.as_posix() in {'SHA256SUMS','KIT.json'}:continue
  if rel.parent.as_posix()=='docs/evidence/r164' and rel.name.startswith('fresh-'):continue
  if p.is_symlink():raise ValueError('symlink in source '+str(rel))
  rows[rel.as_posix()]=(p.read_bytes(),p.stat().st_mode&0o777)
 return rows
def archive(path,payload,kind):
 payload=dict(payload);payload['KIT.json']=((json.dumps(dict(release='R164',profile=kind,date='2026-11-10',base='verified R163 Working Kit'),indent=2)+'\n').encode(),0o644)
 sums=''.join(sha(b)+'  '+n+'\n' for n,(b,mode) in sorted(payload.items()));payload['SHA256SUMS']=(sums.encode(),0o644)
 with ZipFile(path,'w',compression=ZIP_DEFLATED,compresslevel=9) as z:
  for n,(b,mode) in sorted(payload.items()):
   i=ZipInfo('Kru-R164/'+n,(2026,11,10,12,0,0));i.create_system=3;i.external_attr=(stat.S_IFREG|mode)<<16;z.writestr(i,b,compress_type=ZIP_DEFLATED,compresslevel=9)
 with ZipFile(path) as z:
  assert z.testzip() is None
  for line in sums.splitlines():
   h,n=line.split(None,1);assert sha(z.read('Kru-R164/'+n))==h
 return dict(filename=path.name,bytes=path.stat().st_size,sha256=sha(path.read_bytes()),files=len(payload),content_bytes=sum(len(b) for b,mode in payload.values()))
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--checkpoint',action='store_true');ap.add_argument('--output',type=Path,default=W/'deliverables');a=ap.parse_args();a.output.mkdir(exist_ok=True,parents=True)
 current=files();delta={n:v for n,v in current.items() if not (B/n).is_file() or (B/n).read_bytes()!=v[0]}
 if a.checkpoint:
  report=archive(a.output/'Kru-R164-Recovery-Checkpoint.zip',delta,'IN_PROGRESS_NOT_A_RELEASE');print(json.dumps(report));return
 report=dict(working=archive(a.output/'Kru-R164-Working-Kit.zip',current,'private-working-kit'),source_delta=archive(a.output/'Kru-R164-Source-and-Evidence.zip',delta,'delta-on-R163'))
 (a.output/'R164-Package-Identity.json').write_text(json.dumps(report,indent=2)+'\n');print(json.dumps(report))
if __name__=='__main__':main()
