#!/usr/bin/env python3
"""R273 release rollback: binary images, embedded hash and seed metadata.

Every injected interruption is expected to fail while restoring the entire
previous installed state. Does not require Python as a Kru runtime.
"""
from pathlib import Path
import hashlib,subprocess,os,fcntl
ROOT=Path(__file__).resolve().parents[2]
FILES=['kru','kru-wide180','compiler/machine/wide180.sha256',
       'compiler/native_driver/pins.sh','compiler/native_driver/native165.pins',
       'compiler/machine/resource_budget_r273.txt']
FILES += [str(p.relative_to(ROOT)) for p in sorted((ROOT/'compiler/native_driver').glob('driver75.part*.hex'))]

def snapshot():
    return {f:hashlib.sha256((ROOT/f).read_bytes()).hexdigest() for f in FILES}

def main():
    before=snapshot()
    for name,code in [('KRU_R273_PROBE_LIVE_PIN',76),
                      ('KRU_R273_FAIL_BEFORE_PUBLISH',77),
                      ('KRU_R273_FAIL_AFTER_BACKEND',78),
                      ('KRU_R273_FAIL_AFTER_METADATA',79)]:
        env=dict(os.environ);env[name]='1'
        proc=subprocess.run(['sh','tools/development/rebuild_r273.sh'],env=env,
                            cwd=ROOT,capture_output=True,timeout=40)
        assert proc.returncode==code,(name,proc.returncode,proc.stderr[-500:])
        assert snapshot()==before,(name,'a failed build modified the installed release')
    # Hold the same kernel lock from another process: a competing rebuild
    # must fail before modifying binaries, metadata, or installed pins.
    with (ROOT/'.kru-build.lock').open('a+b') as lock:
        fcntl.flock(lock.fileno(),fcntl.LOCK_EX|fcntl.LOCK_NB)
        competing=subprocess.run(['sh','tools/development/rebuild_r273.sh'],
                                 cwd=ROOT,capture_output=True,timeout=8)
        assert competing.returncode==75,competing.stderr[-500:]
        assert snapshot()==before, 'competing build modified installed state'
    proc=subprocess.run([str(ROOT/'kru'),'--version'],capture_output=True,timeout=5)
    assert proc.returncode==0 and b'R273' in proc.stdout,(proc.returncode,proc.stderr)
    assert not list(ROOT.glob('.r273-rebuild.*')),'temporary build directory left behind'
    print('R273 staged-build rollback PASS: 4 injected failures and competing-builder lock; binaries, pin and seed metadata intact')
if __name__=='__main__': main()
