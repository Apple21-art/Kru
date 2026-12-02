#!/usr/bin/env python3
"""Verify fresh ZIP bytes/modes and actual production paths."""
from pathlib import Path
from zipfile import ZipFile
import argparse,hashlib,json,shutil,stat,subprocess as S,time
R=Path(__file__).resolve().parents[2]
sha=lambda b:hashlib.sha256(b).hexdigest()
def main():
 ap=argparse.ArgumentParser();ap.add_argument('archive',type=Path);ap.add_argument('--profile',choices=['working','daily'],required=True);a=ap.parse_args()
 D=R/'build/fresh163'/a.profile
 if D.exists():shutil.rmtree(D)
 D.mkdir(parents=True);logs=R/'build/r163-fresh-logs';logs.mkdir(exist_ok=True)
 with ZipFile(a.archive) as z:
  assert z.testzip() is None
  for i in z.infolist():
   p=Path(i.filename);mode=i.external_attr>>16;assert p.parts[0]=='Kru-R163' and '..' not in p.parts and not p.is_absolute() and not stat.S_ISLNK(mode)
   out=D/p
   if i.is_dir():out.mkdir(exist_ok=True,parents=True)
   else:out.parent.mkdir(exist_ok=True,parents=True);out.write_bytes(z.read(i));out.chmod(mode&0o777 or 0o644)
 F=D/'Kru-R163';lines=(F/'SHA256SUMS').read_text().splitlines()
 for line in lines:h,n=line.split(None,1);assert sha((F/n).read_bytes())==h,n
 commands=[['./kru','bootstrap'],['./kru','fast-build',R/'runtime/pack163/provider.kru','build/all67'],['./build/all67'],
           ['runtime/pack163/loader.elf','runtime/pack163/math163.kpack','1']]
 if a.profile=='working':commands += [['python3','tools/development/rebuild_stages.py'],['bash','tests/unified37/no_host_tools.sh'],['bash','examples/showcase/run.sh'],['python3','tests/r163/modules.py'],['python3','tests/pack163/test_pack.py']]
 rows=[]
 for n,cmd in enumerate(commands):
  cmd=[str(x) for x in cmd];start=time.monotonic();p=S.run(cmd,cwd=F,capture_output=True,timeout=180);log=logs/f'{a.profile}-{n}.log';log.write_bytes(p.stdout+p.stderr)
  rows.append(dict(command=cmd,exit=p.returncode,seconds=time.monotonic()-start,log=log.name,log_sha256=sha(log.read_bytes())))
  assert p.returncode==0,(cmd,p.returncode,p.stderr[-3000:])
 result=dict(status='PASS',profile=a.profile,archive=a.archive.name,sha256=sha(a.archive.read_bytes()),manifest_files=len(lines),commands=rows,
  scope='Fresh extraction and full manifest/CRC/modes, native bootstrap, all67 source/execution and demand pack. Working also rebuilds all five stage ledgers, no-host and20showcases, self-contained module suite and15pack regressions. The120-group full and new R163 focused gates ran separately on identical production files before packaging; unchanged full runtime/developer oracle suites were not all repeated.')
 (R/'docs/evidence/r163'/f'fresh-{a.profile}.json').write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(dict(status='PASS',profile=a.profile,manifest_files=len(lines),commands=len(rows))))
if __name__=='__main__':main()
