#!/usr/bin/env python3
"""Check all archived rebuild entrypoints honor the R273 writer lock.

This executes ONLY the contention path, never a historical publisher.
The compiler binaries/installed source pin must remain untouched. Python is
used to test a native assembly compiler, never in its compiled runtime.
"""
from pathlib import Path
import fcntl
import hashlib
import subprocess

ROOT = Path(__file__).resolve().parents[2]
SCRIPTS = sorted((ROOT/'tools/development').glob('rebuild_r*.sh'))
SENSITIVE = ('kru','kru-wide180','compiler/machine/wide180.sha256')

def digest():
    return {name: hashlib.sha256((ROOT/name).read_bytes()).hexdigest()
            for name in SENSITIVE}

def main():
    assert len(SCRIPTS) >= 82, f'incomplete historical script collection: {len(SCRIPTS)}'
    before = digest()
    with (ROOT/'.kru-build.lock').open('a+b') as lock:
        fcntl.flock(lock.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
        for script in SCRIPTS:
            p = subprocess.run(['sh',str(script)],cwd=ROOT, input=b'',
                               capture_output=True,timeout=5)
            assert p.returncode == 75, (script.name, p.returncode, p.stderr[-200:])
            assert b'another native rebuild' in p.stderr, (script.name,p.stderr[-200:])
        assert digest() == before,'contested rebuild changed installed state'
    # Guard should be cheap, and shell syntax must remain valid even for
    # historical scripts which are intentionally not executed here.
    for script in SCRIPTS:
        p=subprocess.run(['sh','-n',str(script)],capture_output=True,timeout=5)
        assert p.returncode == 0,(script.name,p.stderr[-200:])
    assert digest() == before,'syntax tests changed installed state'
    print(f'R273 cross-generation lock PASS: {len(SCRIPTS)} protected rebuild entrypoints; binary and digest pins preserved')

if __name__=='__main__': main()
