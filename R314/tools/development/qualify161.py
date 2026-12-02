#!/usr/bin/env python3
"""Verify archive bytes/modes and execute a cold extracted R161 toolchain."""
from pathlib import Path
from zipfile import ZipFile
import argparse,hashlib,json,shutil,stat,subprocess as S,time

R=Path(__file__).resolve().parents[2]
ap=argparse.ArgumentParser();ap.add_argument('archive',type=Path)
ap.add_argument('--profile',choices=['working','complete'],required=True)
ap.add_argument('--output',type=Path,required=True);a=ap.parse_args()
D=R/'build/fresh161'/a.profile
if D.exists():shutil.rmtree(D)
D.mkdir(parents=True);a.output.mkdir(parents=True,exist_ok=True)
sha=lambda b:hashlib.sha256(b).hexdigest()
with ZipFile(a.archive) as z:
    assert z.testzip() is None
    for i in z.infolist():
        p=Path(i.filename);assert p.parts[0]=='Kru-R161' and '..' not in p.parts and not p.is_absolute()
        mode=(i.external_attr>>16)&0xffff;assert not stat.S_ISLNK(mode)
        target=D/p
        if i.is_dir():target.mkdir(parents=True,exist_ok=True)
        else:
            target.parent.mkdir(parents=True,exist_ok=True);target.write_bytes(z.read(i));target.chmod(mode&0o777 or 0o644)
F=D/'Kru-R161';manifest=(F/'SHA256SUMS').read_text().splitlines()
for line in manifest:
    digest,name=line.split(None,1);assert sha((F/name).read_bytes())==digest,name
commands=[['./kru','native-bootstrap'],['python3','tools/development/rebuild_stages.py'],
          ['bash','tests/unified37/no_host_tools.sh'],['bash','examples/showcase/run.sh']]
if a.profile=='working':commands += [['bash','tests/r161/run.sh']]
else:
    commands += [['./kru','fast-build','examples/showcase/20_library_composition.kru','build/fresh-math'],
                 ['./build/fresh-math']]
rows=[]
for n,cmd in enumerate(commands):
    start=time.monotonic();p=S.run(cmd,cwd=F,capture_output=True,timeout=180)
    log=a.output/f'R161-Fresh-{a.profile}-{n}.log';log.write_bytes(p.stdout+p.stderr)
    rows.append(dict(command=cmd,exit=p.returncode,seconds=round(time.monotonic()-start,3),log=log.name,log_sha256=sha(log.read_bytes())))
    assert p.returncode==0,(cmd,p.returncode,log.read_text()[-4000:])
result=dict(status='PASS',profile=a.profile,archive=a.archive.name,archive_sha256=sha(a.archive.read_bytes()),
            manifest_files=len(manifest),manifest_verified=True,commands=rows,
            scope='Cold extraction, executable modes, full archive manifest/CRC, native reconstruction, all-five ledger reproduction, blocked-host tools and 20 showcases. Working profile additionally runs the complete R161 capacity oracle; complete profile reexecutes the composed math binary. The 120-group and 22-group numerical suites were run on the identical maintained source/images before packaging, not repeated in full here.')
(a.output/f'R161-Fresh-{a.profile}.json').write_text(json.dumps(result,indent=2)+'\n')
print(json.dumps(dict(status='PASS',profile=a.profile,manifest_files=len(manifest),commands=len(rows))))
