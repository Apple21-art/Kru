#!/usr/bin/env python3
"""Independent parser/SSA qualification. No generated program is executed."""
import collections,json,random,subprocess
from pathlib import Path
root=Path(__file__).resolve().parents[2]
out=root/'evidence/r37/source-mutation';out.mkdir(parents=True,exist_ok=True)
front=root/'build/bootstrap/kru-source37.elf';ssa=root/'build/bootstrap/kru-ssa37.elf'
rng=random.Random(370091)
base=b'fn add(n:i32)->i32 { if n < 4 { ret n+3; }ret n-2; }\npub fn main()->i32 { var i := 0;var sum := 1;while i < 8 { sum=sum+add(i);i=i+1; }ret sum; }'
counts=collections.Counter()
for t in range(2000):
 b=bytearray(base)
 for _ in range(1+rng.randrange(7)):
  pos=rng.randrange(len(b)+1)
  choice=rng.randrange(4)
  if choice==0 and pos<len(b):del b[pos:pos+1+rng.randrange(8)]
  elif choice==1:b[pos:pos]=bytes([rng.randrange(256)])
  elif choice==2 and pos<len(b):b[pos]=rng.randrange(256)
  elif choice==3:b[pos:pos]=rng.choice([b'(',b'{',b';',b'var ',b'/*',b'2147483648',b'ret ',b'&&'])
 p=subprocess.run([str(front)],input=b,capture_output=True,timeout=2)
 if p.returncode not in (0,1):
  (out/'failure.kru').write_bytes(b);raise RuntimeError((t,p.returncode))
 counts['source_accept' if p.returncode==0 else 'source_reject']+=1
 if p.returncode==0:
  q=subprocess.run([str(ssa)],input=p.stdout,capture_output=True,timeout=2)
  if q.returncode not in (0,1):raise RuntimeError(('SSA',t,q.returncode))
  counts['ssa_accept' if q.returncode==0 else 'ssa_reject']+=1
 elif p.stdout:raise RuntimeError(('rejected source wrote bytes',t))
(out/'results.json').write_text(json.dumps({'seed':370091,'mutations':2000,'results':counts,'execution':'compiler stages only; generated programs not executed'},indent=2)+'\n')
print(json.dumps(counts,sort_keys=True))
