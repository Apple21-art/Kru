#!/usr/bin/env python3
"""Deterministic malformed IR32/KCFG corpus; no native crashes or partial output."""
from pathlib import Path
import random,subprocess,tempfile
R=Path(__file__).resolve().parents[2]
T=R/'tools/experimental/r291'
G=(T/'CURRENT').read_text().strip()
BRIDGE=T/'generations'/G/'bridge'
EMITTER=T/'generations'/G/'emitter'
rng=random.Random(2916821)
with tempfile.TemporaryDirectory(prefix='kru-r291-fuzz-') as d:
 p=Path(d)/'valid.ir32'
 c=subprocess.run([str(R/'kru'),'emit-ir32',str(R/'tests/r291/dual_compare.kru'),str(p)],capture_output=True,timeout=5)
 assert c.returncode==0, c.stderr
 ir=p.read_bytes()
 bp=subprocess.run([str(BRIDGE)],input=ir,capture_output=True,timeout=5)
 assert bp.returncode==0
 packet=bp.stdout
 accepted=rejected=0
 for i in range(3200):
    data=bytearray(packet if i%2 else ir)
    for _ in range(1+rng.randrange(4)):
        n=rng.randrange(len(data));data[n]^=1<<rng.randrange(8)
    exe=EMITTER if i%2 else BRIDGE
    res=subprocess.run([str(exe)],input=bytes(data),capture_output=True,timeout=3)
    if res.returncode==0:
        assert len(res.stdout)>0
        accepted+=1
    else:
        assert res.returncode==64 and res.stdout==b'', (i,res.returncode,len(res.stdout))
        rejected+=1
 print(f'R291 mutated IR32/KCFG corpus: 3200 checks; {rejected} rejected, {accepted} structurally accepted; no observed crashes or partial output')
