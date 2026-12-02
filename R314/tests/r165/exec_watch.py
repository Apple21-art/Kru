#!/usr/bin/env python3
"""Build and apply the independent Linux execution observer (developer only)."""
from pathlib import Path
import hashlib,json,os,subprocess as S
R=Path(__file__).resolve().parents[2]
def observer():
 d=R/'build/exec-watch165';d.mkdir(parents=True,exist_ok=True);src=R/'tests/r165/exec_watch.c';out=d/'exec_watch';identity=d/'source.sha256';h=hashlib.sha256(src.read_bytes()).hexdigest()
 if not out.exists() or not identity.exists() or identity.read_text()!=h:
  S.run(['cc','-O2','-std=c11','-Wall','-Wextra','-Werror',str(src),'-o',str(out)],check=True);identity.write_text(h)
 return out
def run(command,report,roots=(R,),*,env=None,input=None,timeout=120):
 report=Path(report);report.parent.mkdir(parents=True,exist_ok=True)
 p=S.run([str(observer()),str(report),*[str(Path(r).resolve()) for r in roots],'--',*[str(x) for x in command]],capture_output=True,input=input,env=env,timeout=timeout)
 j=json.loads(report.read_text());return p,j
if __name__=='__main__':
 d=R/'docs/evidence/r165/native-exec';d.mkdir(parents=True,exist_ok=True)
 good,ok=run([R/'kru','--version'],d/'version.json');assert good.returncode==0 and ok['supported'] and ok['denied']==0
 bad,denied=run(['/bin/bash','-c','exit 0'],d/'shell-negative-control.json');assert bad.returncode==126 and denied['denied']==1 and denied['execs'][0]['canonical'].endswith('/bash')
 print(json.dumps(dict(status='PASS',observer='actual seccomp exec notifications, /proc child memory pathname reads',positive_execs=ok['events'],shell_control_denials=denied['denied'])))
