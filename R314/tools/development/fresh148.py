from pathlib import Path
import hashlib,json,os,tempfile,subprocess as S,zipfile
R=Path(__file__).resolve().parents[2];archive=R.parent/'Kru-R148-Arbitrary-Shape-Arithmetic.zip';env=os.environ.copy();env['PATH']=str(R.parent/'dev-bin148')+':'+env['PATH'];env['LD_LIBRARY_PATH']=str(R.parent/'dev-tools148/usr/lib/x86_64-linux-gnu');env['PYTHONPATH']=str(R.parent/'dev-python148')
with tempfile.TemporaryDirectory(prefix='kru-r148-fresh-') as td:
 d=Path(td)
 with zipfile.ZipFile(archive) as z:
  assert z.testzip() is None;z.extractall(d)
  for x in z.infolist():
   p=d/x.filename
   if p.is_file():p.chmod((x.external_attr>>16)&0o777)
 fresh=d/R.name;count=0
 for line in (fresh/'SHA256SUMS').read_text().splitlines():
  h,n=line.split(None,1);assert hashlib.sha256((fresh/n).read_bytes()).hexdigest()==h;count+=1
 commands=[['./kru','native-bootstrap'],['python3','tools/development/check_runtime140.py'],['bash','tests/r148/run.sh'],['bash','tests/r147/run.sh'],['bash','tests/unified37/no_host_tools.sh']];statuses=[]
 for i,cmd in enumerate(commands):
  with (R/f'evidence/r148/fresh-{i}.log').open('w') as f:p=S.run(cmd,cwd=fresh,env=env,stdout=f,stderr=S.STDOUT)
  statuses.append(dict(command=cmd,exit_code=p.returncode));assert p.returncode==0,cmd
 data=dict(status='PASS',manifest_entries=count,checked_archive_sha256=hashlib.sha256(archive.read_bytes()).hexdigest(),commands=statuses,scope='fresh extraction CRC+all digests; source/object reproduction; arbitrary shape/ABI/guard tests; both-profile inherited checks; no-host reconstruction')
(R/'evidence/r148/fresh-extraction.json').write_text(json.dumps(data,indent=2)+'\n');print(json.dumps(data))
