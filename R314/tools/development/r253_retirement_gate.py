#!/usr/bin/env python3
"""R253 fail-closed *selected* language parity audit.

Cannot authorize mature-backend retirement; ABI, ownership, optimizer,
IEEE-754, debug, bootstrap and cross-generation gates remain incomplete.
"""
from pathlib import Path
from importlib.machinery import SourceFileLoader
import subprocess, tempfile, sys
ROOT=Path(__file__).resolve().parents[2]
old=SourceFileLoader('r252_retirement',str(ROOT/'tools/development/r252_retirement_gate.py')).load_module()
CASES={**old.CASES,
  'floating environment query':'fn main()->i32 {ret fpgetround();}\n',
  'nominal aggregate field access':'struct P {x:i32,y:i32} fn main()->i32 {let p:=P {x:17,y:21};ret p.x+p.y;}\n',
}
def run(*argv):
    return subprocess.run([str(x) for x in argv],cwd=ROOT,capture_output=True,input=b'',timeout=15)

def main():
    passed=[];failed=[];invalid=[]
    with tempfile.TemporaryDirectory(prefix='kru-r253-retirement-') as td:
        d=Path(td)
        for i,(name,source) in enumerate(CASES.items()):
            src=d/f'{i}.kru';src.write_text(source)
            mature=d/f'{i}.mature.elf';wide=d/f'{i}.wide.elf'
            a=run(ROOT/'kru','build',src,mature)
            if a.returncode!=0 or not mature.exists():
                invalid.append(name);continue
            b=run(ROOT/'kru','ssa-wide-native',src,wide)
            if b.returncode!=0 or not wide.exists():
                assert not wide.exists(),(name,'wide emitted partial executable on failure')
                failed.append(name);continue
            c=run(mature);e=run(wide)
            if (c.returncode,c.stdout,c.stderr)==(e.returncode,e.stdout,e.stderr):
                passed.append(name)
            else:failed.append(name+' (observable mismatch)')
    for name in passed:print('PASS   ',name)
    for name in failed:print('BLOCKED',name)
    for name in invalid:print('INVALID AUDIT SAMPLE',name)
    print('R253 sample retirement audit:',len(passed),'pass,',len(failed),'blocked,',len(invalid),'invalid')
    print('RETIREMENT RED: sample parity is insufficient. Preserve mature backend until full language/ABI/ownership/IEEE/DWARF/CPU/bootstrap and performance gates pass.')
    return 1

if __name__=='__main__':sys.exit(main())
