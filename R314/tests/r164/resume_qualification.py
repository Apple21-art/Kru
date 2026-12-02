#!/usr/bin/env python3
"""Audit a completed full-suite prefix and finish its interrupted tail.

This records a combined qualification, never a fictitious uninterrupted exit.
The preserved prefix was run after the R164 image freeze in this workspace.
"""
from pathlib import Path
import hashlib,json,re,subprocess as S
R=Path(__file__).resolve().parents[2]
sha=lambda b:hashlib.sha256(b).hexdigest()
driver=(R/'tests/run.sh').read_text()
suites=re.search(r'suites=\((cli [^\n]+)\)',driver)[1].split()
prefix=(R/'build/r164-full.log').read_text()
assert 'FAIL ' not in prefix
passed=re.findall(r'^PASS (\S+)$',prefix,re.M)
assert passed==suites[:len(passed)] and passed[-1]=='r157'
e=R/'docs/evidence/r164';e.mkdir(parents=True,exist_ok=True)
(e/'regression-prefix.log').write_text(prefix)
rows=[]
commands=[(['bash',f'tests/{s}/run.sh'],s) for s in suites[len(passed):]]
commands += [(['bash','tests/unified37/no_host_tools.sh'],'no-host'),(['bash','examples/showcase/run.sh'],'showcases')]
for cmd,name in commands:
 p=S.run(cmd,cwd=R,capture_output=True)
 log=e/f'regression-tail-{name}.log';log.write_bytes(p.stdout+p.stderr)
 rows.append(dict(name=name,command=cmd,exit=p.returncode,log=log.name,sha256=sha(log.read_bytes())))
 print(('PASS ' if p.returncode==0 else 'FAIL ')+name,flush=True)
 if p.returncode:raise SystemExit(p.returncode)
pins={p:sha((R/p).read_bytes()) for p in ['compiler/pins.sh','compiler/fused/pins.sh','compiler/native_driver/pins.sh','kru','tests/run.sh']}
result=dict(status='PASS',method='Preserved interrupted full-suite prefix plus sequential tail in same frozen workspace; not an uninterrupted full command exit',suite_groups=len(suites),prefix_groups=len(passed),prefix_sha256=sha(prefix.encode()),pins=pins,tail=rows)
(e/'regression-combined.json').write_text(json.dumps(result,indent=2)+'\n')
print(json.dumps(dict(status='PASS',suite_groups=len(suites),prefix_groups=len(passed),tail_groups=len(suites)-len(passed))))
