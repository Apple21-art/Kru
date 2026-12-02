#!/usr/bin/env python3
"""R281: no historical rebuild entrypoint may bypass cooperative writer lock."""
from pathlib import Path
import subprocess,fcntl,hashlib
ROOT=Path(__file__).resolve().parents[2]
SCRIPTS=sorted((ROOT/'tools/development').glob('rebuild_r*.sh'))
assert len(SCRIPTS)>=90,len(SCRIPTS)
def state():
    return (hashlib.sha256((ROOT/'compiler/machine/wide180.sha256').read_bytes()).digest(),
            (ROOT/'.kru-current').readlink())
before=state()
with (ROOT/'.kru-build.lock').open('a+b') as lock:
    fcntl.flock(lock,fcntl.LOCK_EX|fcntl.LOCK_NB)
    for script in SCRIPTS:
        p=subprocess.run(['sh',str(script)],cwd=ROOT,capture_output=True,timeout=7)
        assert p.returncode==75,(script.name,p.returncode,p.stderr[-250:])
        assert state()==before,(script.name,'build modified selected generation or root pin')
assert state()==before
print('R281 cross-generation cooperative writer lock:',len(SCRIPTS),'entrypoints rejected contention')
