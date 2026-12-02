# Development-only; the production compiler uses native assembly.
from pathlib import Path
import random, subprocess, tempfile, os, sys, struct, time
ROOT=Path(__file__).resolve().parents[2]
BASE=(ROOT/'tests/r218/valid_xmm_branch_target.raw').read_bytes()
BASE2=(ROOT/'tests/r219/raw_valid_fd.raw').read_bytes()
rng=random.Random(220)
kind_counts={}
crashes=[]
with tempfile.TemporaryDirectory() as t:
  p=Path(t)/'fuzz.raw'; o=Path(t)/'prog.elf'
  for i in range(800):
    b=bytearray(rng.choice([BASE, BASE2]))
    for _ in range(rng.randint(1, 5)):
      typ=rng.randint(0,4)
      j=rng.randrange(len(b))
      if typ==0:b[j]^=1<<rng.randrange(8)
      if typ==1:b[j]=rng.randrange(256)
      if typ==2:b[j:j+1]=rng.randbytes(rng.randrange(0,4))
      if typ==3:del b[j:min(len(b),j+rng.randrange(1,5))]
      if typ==4:b[j:j]=rng.randbytes(rng.randrange(1,4))
    p.write_bytes(b)
    o.unlink(missing_ok=True)
    try:
      r=subprocess.run([str(ROOT/'kru-wide180'),str(p),str(o)],capture_output=True,timeout=0.25)
      kind=str(r.returncode)
      if r.returncode<0:crashes.append((i,kind,bytes(b)))
    except subprocess.TimeoutExpired:
      kind='timeout';crashes.append((i,kind,bytes(b)))
    kind_counts[kind]=kind_counts.get(kind,0)+1
    if len(crashes)>=15:break
  print('distribution',kind_counts)
  print('crashes',[(i,k) for i,k,_ in crashes])
  if crashes: raise SystemExit('R220 raw fuzz crashed/hung: '+str([(i,k) for i,k,_ in crashes]))
