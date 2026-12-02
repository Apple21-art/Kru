#!/usr/bin/env python3
"""R291 publication and reader-consistency checks (offline tests only)."""
import fcntl,hashlib,os,subprocess,tempfile
from pathlib import Path
R=Path(__file__).resolve().parents[2]
T=R/'tools/experimental/r291'
B=T/'build_source.sh'
REBUILD=T/'rebuild.sh'
GEN=(T/'CURRENT').read_text().strip()
PAIR=T/'generations'/GEN
checks=0

def file_sha(f):return hashlib.sha256(Path(f).read_bytes()).hexdigest()
old=(GEN,file_sha(PAIR/'bridge'),file_sha(PAIR/'emitter'),file_sha(R/'.kru-current/kru'))
# The normal regression rebuild must be reproducible at the binary level.
p=subprocess.run(['sh',str(REBUILD)],cwd=R,capture_output=True,timeout=20)
assert p.returncode==0,(p.returncode,p.stderr)
assert (T/'CURRENT').read_text().strip()==GEN
assert (GEN,file_sha(PAIR/'bridge'),file_sha(PAIR/'emitter'),file_sha(R/'.kru-current/kru'))==old
checks+=4
# Rebuilder must reject all concurrent writers without altering selected bits.
with (R/'.kru-build.lock').open('r+b') as f:
    fcntl.flock(f,fcntl.LOCK_EX | fcntl.LOCK_NB)
    p=subprocess.run(['sh',str(REBUILD)],cwd=R,capture_output=True,timeout=15)
    assert p.returncode==75 and b'active compiler writer' in p.stderr
    fcntl.flock(f,fcntl.LOCK_UN)
checks+=1
assert (GEN,file_sha(PAIR/'bridge'),file_sha(PAIR/'emitter')) == old[:3]
checks+=1
with tempfile.TemporaryDirectory(prefix='kru-r291-pub-') as td:
    d=Path(td)
    output=d/'program.elf'
    args=['sh',str(B),str(R/'tests/r291/dual_compare.kru'),str(output)]
    p=subprocess.run(args,cwd=R,capture_output=True,timeout=8)
    assert p.returncode==0 and output.exists()
    checks+=1
    first_sha=file_sha(output)
    p=subprocess.run(args,cwd=R,capture_output=True,timeout=8)
    assert p.returncode==17 and file_sha(output)==first_sha
    checks+=1
    r=subprocess.run([str(output)],input=b'\x03\x02',capture_output=True,timeout=3)
    assert r.returncode==0 and int.from_bytes(r.stdout,'little')==7
    checks+=1
    # Unsupported source must not create a candidate output.
    bad=d/'bad.kru'
    bad.write_text('fn main()->i64{var v:i64=0;let a:i32=getc();let b:i32=getc();let c:i32=getc();if a>b{v=1;}ret v;}')
    target=d/'not-published.elf'
    p=subprocess.run(['sh',str(B),str(bad),str(target)],cwd=R,capture_output=True,timeout=8)
    assert p.returncode!=0 and not target.exists()
    checks+=1
print(f'R291 release safety: {checks} checks passed')
