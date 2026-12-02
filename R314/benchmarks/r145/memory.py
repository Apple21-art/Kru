#!/usr/bin/env python3
from pathlib import Path
import subprocess,json,hashlib
ROOT=Path(__file__).resolve().parents[2];D=ROOT/'build/r145';M=(1<<64)-1;n=65536;rows=[]
subprocess.run(['gcc','-O2','-Wall','-Wextra','-Werror',ROOT/'benchmarks/r145/memory.c','-ldl','-o',D/'memory'],check=True)
for seed in (145,146,147):
 state=seed;a=[];b=[]
 def draw():
  global state
  state^=(state<<13)&M;state^=state>>7;state^=(state<<17)&M;return state
 for _ in range(n):a.append(draw());b.append(draw())
 a[-1]|=1<<63;b[-1]|=1<<63
 x=int.from_bytes(b''.join(v.to_bytes(8,'little') for v in a),'little')
 y=int.from_bytes(b''.join(v.to_bytes(8,'little') for v in b),'little')
 wanted=(x*y).to_bytes(16*n,'little')
 for family in ('math52','bigint53'):
  for version in ('baseline','candidate'):
   product=D/f'memory-{family}-{version}-{seed}.bin';so=D/f'{family}-{version}.so'
   r=subprocess.run(['taskset','-c','0',D/'memory',so,str(n),str(seed),product],check=True,capture_output=True,text=True)
   value=json.loads(r.stdout);actual=product.read_bytes();assert actual==wanted
   value.update(family=family,version=version,seed=seed,output_sha256=hashlib.sha256(actual).hexdigest(),observer_sha256=hashlib.sha256((D/'memory').read_bytes()).hexdigest(),library_sha256=hashlib.sha256(so.read_bytes()).hexdigest())
   rows.append(value);product.unlink()
(ROOT/'evidence/r145/memory.json').write_text(json.dumps(dict(scope='isolated prefaulted single-product process, not general application RSS',rows=rows,exact_products=12),indent=2)+'\n')
print(json.dumps(rows,indent=2))
