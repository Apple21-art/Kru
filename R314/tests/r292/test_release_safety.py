#!/usr/bin/env python3
"""R292 release safety, unchanged native pins and explicit fallback controls."""
import fcntl
import hashlib
from pathlib import Path
import subprocess
import tempfile
R=Path(__file__).resolve().parents[2]
T=R/'tools/experimental/r292'
REBUILD=T/'rebuild.sh'
G=(T/'CURRENT').read_text().strip()
PAIR=T/'generations'/G
C=0

def check(flag,message):
 global C
 C+=1
 if not flag:raise AssertionError(message)

def sh(path):return hashlib.sha256(Path(path).read_bytes()).hexdigest()

before={str(p):sh(p) for p in (R/'kru',R/'kru-wide180',R/'compiler/machine/wide180.sha256',
                                PAIR/'bridge',PAIR/'emitter',
                                R/'tools/experimental/r291/CURRENT')}
p=subprocess.run(['sh',REBUILD],cwd=R,capture_output=True,timeout=25)
check(p.returncode==0,('rebuild',p.returncode,p.stderr))
check((T/'CURRENT').read_text().strip()==G,'generation changed under reproducible build')
check(before=={k:sh(k) for k in before},'selected/pinned binary was modified')
with (R/'.kru-build.lock').open('r+b') as f:
 fcntl.flock(f,fcntl.LOCK_EX | fcntl.LOCK_NB)
 p=subprocess.run(['sh',REBUILD],cwd=R,capture_output=True,timeout=15)
 check(p.returncode==75,('writer lock violated',p.returncode,p.stderr))
 fcntl.flock(f,fcntl.LOCK_UN)
check(before=={k:sh(k) for k in before},'pinned files changed under lock contention')
with tempfile.TemporaryDirectory(prefix='kru-r292-release-') as td:
 d=Path(td)
 o=d/'first.elf'
 p=subprocess.run(['sh',T/'build_source.sh',R/'tests/r291/dual_compare.kru',o],cwd=R,capture_output=True,timeout=10)
 check(p.returncode==0 and o.is_file(),('new build',p.returncode,p.stderr))
 original=sh(o)
 p=subprocess.run(['sh',T/'build_source.sh',R/'tests/r291/dual_compare.kru',o],cwd=R,capture_output=True,timeout=10)
 check(p.returncode==17 and sh(o)==original,'output was overwritten')
 check(not list(d.glob('.kru-r292.*')),'temporary build directory left behind')
 p=subprocess.run([o],input=b'\x03\x02',cwd=R,capture_output=True,timeout=5)
 check((p.returncode,p.stdout)==(7,b''),'ABI execution after release mismatch')
 bad=d/'bad.kru';bad.write_text('fn main()->i32{ret nonexistent;}\n')
 out=d/'invalid.elf'
 p=subprocess.run(['sh',T/'unified_build.sh',bad,out,'--auto'],cwd=R,capture_output=True,timeout=10)
 check(p.returncode!=0 and not out.exists(),'invalid source published ELF')
check(before=={k:sh(k) for k in before},'release tests changed production pins')
print('R292 native ABI publication safety:',C,'checks passed')
