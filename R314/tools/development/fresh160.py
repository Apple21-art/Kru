#!/usr/bin/env python3
"""CRC/manifests and fresh-extraction gates on the exact delivery archives."""
from pathlib import Path
from zipfile import ZipFile
import hashlib,json,subprocess as S,os,shutil,time
R=Path(__file__).resolve().parents[2];W=R.parents[1];OUT=W/'deliverables';D=R/'build/r160-fresh';D.mkdir(parents=True,exist_ok=True)
results=[];sha=lambda b:hashlib.sha256(b).hexdigest()
for label in ['Working-Kit','Complete-Evidence']:
 p=OUT/f'Kru-R160-{label}.zip';dest=D/label
 if dest.exists():shutil.rmtree(dest)
 dest.mkdir()
 with ZipFile(p) as z:
  assert z.testzip() is None
  for i in z.infolist():
   assert '..' not in Path(i.filename).parts and not i.filename.startswith('/')
   z.extract(i,dest);q=dest/i.filename
   if i.external_attr>>16&0o777:q.chmod(i.external_attr>>16&0o777)
 root=dest/'Kru-R160';lines=(root/'SHA256SUMS').read_text().splitlines()
 for line in lines:
  h,n=line.split(None,1);assert sha((root/n).read_bytes())==h,n
 results.append(dict(archive=p.name,sha256=sha(p.read_bytes()),manifest_entries=len(lines),CRC='PASS',manifest='PASS'))
 if label=='Working-Kit':
  for q in root.rglob('*'):
   if q.is_file() and q.name not in {'KIT.json','SHA256SUMS','R160_FILE_CHANGES.json'}:assert q.read_bytes()==(R/q.relative_to(root)).read_bytes(),q
  commands=[('bootstrap',['./kru','native-bootstrap']),('science-reconstruct',['./kru','runtime','object','science160','science.o']),('no-host',['bash','tests/unified37/no_host_tools.sh']),('showcases',['bash','examples/showcase/run.sh']),('native-ledger',['python3','tests/r160/check_native.py']),('compiler-ledgers',['python3','tools/development/rebuild_stages.py'])]
  for name,cmd in commands:
   start=time.monotonic();v=S.run(cmd,cwd=root,env=os.environ.copy(),stdout=S.PIPE,stderr=S.STDOUT)
   (OUT/f'R160-Fresh-{name}.log').write_bytes(v.stdout);row=dict(gate=name,command=cmd,exit=v.returncode,seconds=time.monotonic()-start);results.append(row);print(row,flush=True)
   assert v.returncode==0,(name,v.stdout[-2500:])
(OUT/'R160-Qualification.json').write_text(json.dumps(dict(status='PASS',scope='Both exact archive CRC/manifests; every current retained file equals verified tree; fresh working extraction checks as listed. This does not repeat every unchanged historical oracle.',results=results),indent=2)+'\n')
print('Fresh R160 archives PASS',flush=True)
