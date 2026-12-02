"""Extract both exact kits,verify digests/selected files,run real compact-kit gates."""
from pathlib import Path
import zipfile,hashlib,json,subprocess as S,os,shutil
R=Path(__file__).resolve().parents[2];D=R/'build/r159-fresh';D.mkdir(parents=True,exist_ok=True);results=[]
for profile,name in [('full','Kru-R159-Complete-Evidence.zip'),('working','Kru-R159-Working-Kit.zip')]:
 dest=D/profile
 if dest.exists():shutil.rmtree(dest)
 dest.mkdir();archive=R.parent/name
 with zipfile.ZipFile(archive) as z:
  assert z.testzip() is None
  for i in z.infolist():
   assert '..' not in Path(i.filename).parts and not i.filename.startswith('/');z.extract(i,dest)
   if (i.external_attr>>16)&0o777:(dest/i.filename).chmod((i.external_attr>>16)&0o777)
 root=dest/'Kru-R159';lines=(root/'SHA256SUMS').read_text().splitlines()
 for line in lines:
  h,n=line.split(None,1);assert hashlib.sha256((root/n).read_bytes()).hexdigest()==h
 results.append(dict(profile=profile,sha256=hashlib.sha256(archive.read_bytes()).hexdigest(),manifest_entries=len(lines),status='PASS'))
 if profile=='working':
  # Every retained source/executable/test is exactly its complete-tree counterpart.
  for p in root.rglob('*'):
   if p.is_file() and p.name not in ['KIT.json','SHA256SUMS']:assert p.read_bytes()==(R/p.relative_to(root)).read_bytes()
  assert not list(root.glob('README_R*')) and not list(root.glob('*FILE_CHANGES*'))
  assert len(list((root/'docs').glob('R*-*REPORT*')))==0
  assert len((root/'KRU.md').read_bytes())<18000
  env=os.environ.copy();env['PATH']=str(R.parent/'dev-bin148')+':'+env['PATH'];env['LD_LIBRARY_PATH']=str(R.parent/'dev-tools148/usr/lib/x86_64-linux-gnu');env['PYTHONPATH']=os.environ.get('KRU_DEV_PYTHON_PATH',str(R.parent/'dev-python154'))
  env['KRU_QEMU153']=str(R.parent/'dev-qemu153/usr/bin/qemu-x86_64-static')
  env['CPATH']=str(R.parent/'dev-tools148/usr/include')+':'+str(R.parent/'dev-tools148/usr/include/x86_64-linux-gnu');env['LIBRARY_PATH']=str(R.parent/'dev-tools148/usr/lib/x86_64-linux-gnu')
  for label,cmd in [('new-numerics',['bash','tests/r159/run.sh']),('native-abi',['bash','tests/r155/run.sh']),('native-arithmetic',['bash','tests/r148/run.sh']),('no-host',['bash','tests/unified37/no_host_tools.sh']),('showcases',['bash','examples/showcase/run.sh']),('ledger-rebuild',['python3','tools/development/rebuild_stages.py'])]:
   p=S.run(cmd,cwd=root,env=env,stdout=S.PIPE,stderr=S.STDOUT);(R.parent/f'R159-fresh-{label}.log').write_bytes(p.stdout);results.append(dict(gate=label,exit=p.returncode));print(label,p.returncode,flush=True);assert p.returncode==0,(label,p.stdout[-4000:])
 (R.parent/'R159-fresh-verification.json').write_text(json.dumps(results,indent=2)+'\n')
print('Both manifests and fresh compact-kit qualification PASS',flush=True)
