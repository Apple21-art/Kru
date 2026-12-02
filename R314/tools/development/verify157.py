"""Record every suite's independent exit status; capture before saving logs."""
from pathlib import Path
import subprocess as S,os,json,re,time,sys
R=Path(__file__).resolve().parents[2];E=R/'evidence/r157';D=E/'suite-logs';D.mkdir(exist_ok=True);env=os.environ.copy();env['PATH']=str(R.parent/'dev-bin148')+':'+env['PATH'];env['LD_LIBRARY_PATH']=str(R.parent/'dev-tools148/usr/lib/x86_64-linux-gnu');env['PYTHONPATH']=os.environ.get('KRU_DEV_PYTHON_PATH',str(R.parent/'dev-python154'));env['CPATH']=str(R.parent/'dev-tools148/usr/include')+':'+str(R.parent/'dev-tools148/usr/include/x86_64-linux-gnu');env['LIBRARY_PATH']=str(R.parent/'dev-tools148/usr/lib/x86_64-linux-gnu');env['KRU_QEMU153']=str(R.parent/'dev-qemu153/usr/bin/qemu-x86_64-static');source=(R/'tests/run.sh').read_text();groups=[x for x in re.findall(r'suites=\(([^)]*)\)',source) if x.strip()];results=[]
if '--resume' in sys.argv:
 results=[x for x in json.loads((E/'direct-verification.json').read_text()) if x['returncode']==0]
for mode,names in [('full',groups[0].split()),('runtime',groups[1].split())]:
 for name in names:
  if any(x['mode']==mode and x['suite']==name for x in results):continue
  cmd=['bash',f'tests/{name}/'+('smoke.sh' if name=='r58' else 'run.sh')];start=time.time();p=S.run(cmd,cwd=R,env=env,stdout=S.PIPE,stderr=S.STDOUT);(D/f'{mode}-{name}.log').write_bytes(p.stdout)
  results.append(dict(mode=mode,suite=name,command=cmd,returncode=p.returncode,wall_seconds=time.time()-start));(E/'direct-verification.json').write_text(json.dumps(results,indent=2)+'\n');print(mode,name,p.returncode,flush=True)
  assert p.returncode==0,(name,p.stdout[-1500:])
for name,cmd in [('no-host',['bash','tests/unified37/no_host_tools.sh']),('showcases',['bash','examples/showcase/run.sh'])]:
 p=S.run(cmd,cwd=R,env=env,stdout=S.PIPE,stderr=S.STDOUT);(D/(name+'.log')).write_bytes(p.stdout);results.append(dict(mode='integration',suite=name,command=cmd,returncode=p.returncode));(E/'direct-verification.json').write_text(json.dumps(results,indent=2)+'\n');assert p.returncode==0,(name,p.stdout[-1500:])
print('Complete per-suite verification PASS',flush=True)
