"""Qualify an exact archive extraction; records results outside that archive."""
from pathlib import Path
import hashlib,json,subprocess as S,tempfile,zipfile,os
R=Path(__file__).resolve().parents[2];archive=R.parent/'Kru-R150-Native-Function-IR.zip';results=[]
with tempfile.TemporaryDirectory(prefix='kru-r150-fresh-') as td:
 d=Path(td)
 with zipfile.ZipFile(archive) as z:
  assert z.testzip() is None
  for item in z.infolist():
   assert not item.filename.startswith('/') and '..' not in Path(item.filename).parts
   z.extract(item,d);mode=(item.external_attr>>16)&0o777
   if mode:(d/item.filename).chmod(mode)
 p=d/'Kru-R150'
 entries=(p/'SHA256SUMS').read_text().splitlines()
 for line in entries:
  digest,name=line.split(None,1);assert hashlib.sha256((p/name).read_bytes()).hexdigest()==digest
 env=os.environ.copy();env['PATH']=str(R.parent/'dev-bin148')+':'+env['PATH'];env['LD_LIBRARY_PATH']=str(R.parent/'dev-tools148/usr/lib/x86_64-linux-gnu');env['PYTHONPATH']=str(R.parent/'dev-python148')
 for label,cmd in [('focused',['bash','tests/r150/run.sh']),('native-no-host',['bash','tests/unified37/no_host_tools.sh']),('ledger-rebuild',['python3','tools/development/rebuild_stages.py'])]:
  v=S.run(cmd,cwd=p,env=env,stdout=S.PIPE,stderr=S.STDOUT);(R.parent/f'R150-fresh-{label}.log').write_bytes(v.stdout);results.append(dict(gate=label,exit=v.returncode));assert v.returncode==0,(label,v.stdout[-2500:])
report=dict(archive_sha256=hashlib.sha256(archive.read_bytes()).hexdigest(),manifest_entries=len(entries),fresh_extraction=True,results=results)
(R.parent/'R150-fresh-verification.json').write_text(json.dumps(report,indent=2)+'\n');print(json.dumps(report))
