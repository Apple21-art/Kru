#!/usr/bin/env python3
"""R283 bounded malformed ELF-link-input corpus; offline-only Python oracle."""
from pathlib import Path
import random, struct, subprocess, sys
ROOT=Path(__file__).resolve().parents[2]
LINK=Path(sys.argv[1]).resolve() if len(sys.argv)>1 else ROOT/'.kru-current/kru-phi-cfg-link'
MACHINE=ROOT/'.kru-current/kru-phi-machine'
rows=[(3,8,11,113,200,111,1),(3,9,11,0,200,112,1)]
manifest=b'KSED280!'+struct.pack('<II',1,len(rows))+b''.join(struct.pack('<7I',*v) for v in rows)

def run(cmd,payload):
    return subprocess.run([str(cmd)] if cmd==LINK else [str(cmd),'0'],input=payload,capture_output=True,timeout=5)

a=run(MACHINE,manifest)
assert a.returncode==0
a=a.stdout
b=subprocess.run([str(MACHINE),'1'],input=manifest,capture_output=True,timeout=5)
assert b.returncode==0
b=b.stdout
n=struct.unpack_from('<I',a,32)[0]
prefix=b'KCFG283!'+struct.pack('<6I',1,1,1,n,len(a),len(b)) + b'\0'*(8*n)
valid=prefix+a+b
assert run(LINK,valid).returncode==0
r=random.Random(0x2837)
checked=0
for i in range(3200):
    if i%5==0:
        blob=valid[:r.randrange(len(valid))]
    elif i%5==1:
        blob=valid + r.randbytes(r.randrange(1,32))
    elif i%5==2:
        blob=bytearray(valid)
        idx=r.choice([*range(0,12), *range(20,32)])
        blob[idx]^=1<<r.randrange(8)
        blob=bytes(blob)
    elif i%5==3:
        blob=bytearray(valid)
        # Both R282 code bodies are instruction-exact and must reject any bit flips.
        which=r.choice((a,b))
        base=len(prefix)+(len(a) if which is b else 0)
        body=base+48+8*n+12*struct.unpack_from('<I',which,36)[0]
        idx=body+r.randrange(struct.unpack_from('<I',which,44)[0])
        blob[idx]^=1<<r.randrange(8)
        blob=bytes(blob)
    else:
        blob=r.randbytes(r.randrange(0,180))
    p=run(LINK,blob)
    assert p.returncode==64 and not p.stdout,(i,p.returncode,len(p.stdout))
    checked+=1
# A claimed over-budget input is never partially emitted.
for payload in (b'X'*1000001,valid+b'\0'*1000001):
    p=run(LINK,payload)
    assert p.returncode==64 and not p.stdout
    checked+=1
print(f'R283 malformed CFG linker corpus: {checked:,} rejected; no observed crashes or partial outputs')
