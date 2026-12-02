#!/usr/bin/env python3
"""R292 native ABI emitter malformed-IR/packet hardening: 3,200 mutations."""
from pathlib import Path
import random
import subprocess
import tempfile
R=Path(__file__).resolve().parents[2]
T=R/'tools/experimental/r292'
GEN=(T/'CURRENT').read_text().strip()
BRIDGE=T/'generations'/GEN/'bridge'
EMITTER=T/'generations'/GEN/'emitter'
rng=random.Random(292)
with tempfile.TemporaryDirectory(prefix='kru-r292-fuzz-') as directory:
 t=Path(directory)
 source=R/'tests/r291/dual_compare.kru'
 out=t/'source.ir32'
 p=subprocess.run([R/'kru','emit-ir32',source,out],cwd=R,capture_output=True,timeout=10)
 assert p.returncode==0,(p.returncode,p.stderr)
 ir=out.read_bytes()
 bp=subprocess.run([BRIDGE],input=ir,capture_output=True,timeout=5)
 assert bp.returncode==0,(bp.returncode,bp.stderr)
 wire=bp.stdout
 accepted=rejected=0
 for i in range(3200):
  data=bytearray(ir if i%2==0 else wire)
  for _ in range(1+rng.randrange(4)):
   n=rng.randrange(len(data));data[n]^=1<<rng.randrange(8)
  exe=BRIDGE if i%2==0 else EMITTER
  res=subprocess.run([exe],input=bytes(data),capture_output=True,timeout=5)
  if res.returncode==0:
   assert (len(res.stdout)>4 and (res.stdout.startswith(b'KCFG284!') if i%2==0 else res.stdout.startswith(b'\x7fELF'))), (i, 'accepted invalid magic')
   accepted+=1
  else:
   assert res.returncode==64 and res.stdout==b'',(i,res.returncode,len(res.stdout))
   rejected+=1
 print('R292 malformed native ABI packet corpus:',accepted+rejected,'mutations;',rejected,'rejected;',accepted,'structurally accepted; no observed native crashes')
