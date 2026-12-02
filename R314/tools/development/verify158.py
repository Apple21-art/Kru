"""Run the actual complete project commands, retain logs and per-suite results."""
from pathlib import Path
import subprocess as S,os,json,re,time
R=Path(__file__).resolve().parents[2];E=R/'evidence/r158';env=os.environ.copy()
for k,v in {'PATH':str(R.parent/'dev-bin148')+':'+env['PATH'],'LD_LIBRARY_PATH':str(R.parent/'dev-tools148/usr/lib/x86_64-linux-gnu'),'PYTHONPATH':os.environ.get('KRU_DEV_PYTHON_PATH',str(R.parent/'dev-python154')),'CPATH':str(R.parent/'dev-tools148/usr/include')+':'+str(R.parent/'dev-tools148/usr/include/x86_64-linux-gnu'),'LIBRARY_PATH':str(R.parent/'dev-tools148/usr/lib/x86_64-linux-gnu'),'KRU_QEMU153':str(R.parent/'dev-qemu153/usr/bin/qemu-x86_64-static')}.items():env[k]=v
with (E/'budget-progress.log').open('w') as h:S.run(['taskset','-c','0','python3',str(R/'benchmarks/r158/budget.py')],cwd=R,env=env,stdout=h,stderr=S.STDOUT,check=True)
lists=[x for x in re.findall(r'suites=\(([^)]*)\)',(R/'tests/run.sh').read_text()) if x.strip()];results=[]
for mode,names in [('full',lists[0].split()),('runtime',lists[1].split())]:
 start=time.time();cmd=[str(R/'kru'),'test','--'+mode];p=S.run(cmd,cwd=R,env=env,capture_output=True);log=p.stdout+p.stderr;(E/f'project-{mode}.log').write_bytes(log)
 passed=set(re.findall(rb'^PASS (\S+)\r?$',log,re.M));matched=[n for n in names if n.encode() in passed]
 results += [dict(mode=mode,suite=n,returncode=0 if n in matched else 1) for n in names]
 (E/'direct-verification.json').write_text(json.dumps(results,indent=2)+'\n')
 print(mode,'exit',p.returncode,'groups',len(matched),'of',len(names),'seconds',round(time.time()-start,2),flush=True)
 assert p.returncode==0 and len(matched)==len(names),(mode,log[-4000:])
print('Actual project full/runtime commands PASS; full includes no-host and17showcases',flush=True)
