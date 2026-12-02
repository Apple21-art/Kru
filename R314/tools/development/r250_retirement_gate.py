#!/usr/bin/env python3
"""Hard gate for removal of Kru's legacy backend.

A successful ordinary build is the compatibility baseline. The proposed sole
production wide backend must compile and execute the same program, with the
same observable exit code and output. A failed feature remains BLOCKED.

This is developer/test tooling, NOT part of Kru's native compiler/runtime.
"""
from pathlib import Path
import subprocess, tempfile

ROOT=Path(__file__).resolve().parents[2]
KRU=ROOT/'kru'
CASES={
 'basic i32': 'fn main()->i32 {ret 19;}\n',
 'branch value merge': '''fn main()->i32 {var x:i32=2; if x==2 {x=9;} else {x=15;} ret x;}\n''',
 'loop carried update': '''fn main()->i32 {var s:i32=0; for i in 0..5 {s=s+i;} ret s;}\n''',
 'recursive call': '''fn f(n:i32)->i32 {if n==0 {ret 0;} ret 1+f(n-1);} fn main()->i32 {ret f(8);}\n''',
 'typed f64 arithmetic': '''fn double(x:f64)->f64 {ret x*float64(2);} fn main()->i32 {ret double(float64(3))==float64(6);}\n''',
 'buffer read/write': '''fn main()->i32 {var b:buffer=buf(8);set(b,0,37);ret get(b,0);}\n''',
 'owned buffer': '''fn main()->i32 {own b:buffer=buf(4);set(b,0,18);ret b[0];}\n''',
 'libm sqrt': '''fn main()->i32 {if sqrt64(float64(16))==float64(4) {ret 1;} ret 0;}\n''',
 'console output': '''fn main()->i32 {puts("test");ret 0;}\n''',
}

def run(*args):
    return subprocess.run([str(x) for x in args],cwd=ROOT,capture_output=True,timeout=30)

def main():
    passes=[];blocks=[]
    with tempfile.TemporaryDirectory(prefix='kru-retirement-gate-') as tmp:
        d=Path(tmp)
        for i,(name,source) in enumerate(CASES.items()):
            src=d/(str(i)+'.kru');old=d/(str(i)+'.old.elf');new=d/(str(i)+'.wide.elf')
            src.write_text(source)
            legacy=run(KRU,'build',src,old)
            if legacy.returncode!=0:
                raise RuntimeError(f'Invalid baseline {name}: {legacy.stderr!r}')
            old_run=run(old)
            future=run(KRU,'ssa-wide-native',src,new)
            if future.returncode!=0 or not new.exists():
                blocks.append((name,'wide build rejected known-good source'))
                continue
            new_run=run(new)
            if (new_run.returncode,new_run.stdout,new_run.stderr)!=(old_run.returncode,old_run.stdout,old_run.stderr):
                blocks.append((name,'different exit/status/output'))
            else:passes.append(name)
    for name in passes: print(f'PASS    {name}')
    for name,why in blocks: print(f'BLOCKED {name}: {why}')
    print(f'Legacy retirement gate: {len(passes)} pass, {len(blocks)} BLOCKED.')
    if blocks:print('DO NOT REMOVE legacy backend. Public kru build must remain intact.')
    else:print('Feature smoke gate cleared. Deep ABI/ownership/ISA/SSA/debug/performance gates still required before removal.')
    return 1 if blocks else 0

if __name__=='__main__':raise SystemExit(main())
