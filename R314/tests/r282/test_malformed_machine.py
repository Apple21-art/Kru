#!/usr/bin/env python3
"""R282 structured-malformation corpus and no-crash gate; offline Python only."""
from pathlib import Path
import random,struct,subprocess,sys
ROOT=Path(__file__).resolve().parents[2]
BIN=Path(sys.argv[1]).resolve() if len(sys.argv)>1 else ROOT/'.kru-current/kru-phi-machine'
r=random.Random(0x282BAD)
checks=0
base=b'KSED280!'+struct.pack('<II',1,3)+b''.join(struct.pack('<7I',*[0,10,12,1,10+i,20+i,1]) for i in range(3))
def run(data):
 global checks
 p=subprocess.run([BIN,'0'],input=data,capture_output=True,timeout=2)
 checks+=1
 assert p.returncode in (0,64),(checks,'unexpected failure/crash',p.returncode)
 if p.returncode==0:assert p.stdout.startswith(b'KMCF282!'),(checks,'wrong output')
 else:assert not p.stdout,(checks,'partial output on invalid packet')
for _ in range(900):
 size=r.randrange(0,280)
 run(r.randbytes(size))
for _ in range(1100):
 b=bytearray(base)
 for __ in range(r.randrange(1,8)):
  if r.random()<.28 and b:
   del b[r.randrange(len(b))]
  elif r.random()<.28:
   b.extend(r.randbytes(r.randrange(1,14)))
  elif b:
   idx=r.randrange(len(b));b[idx]=r.randrange(256)
 run(b)
print(f'R282 malformed native Machine packets: {checks:,} tested; no observed crashes or invalid partial outputs')
