#!/usr/bin/env python3
"""Generate independent modular affine oracles; compile via first-party Kru only."""
import hashlib,json,random,subprocess,tempfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
rng=random.Random(0xAFFFF)
def ref(x,a,b,n,bits):
 mask=(1<<bits)-1
 out=x;mul=a;add=b
 while n:
  if n&1:out=(out*mul+add)&mask
  add=(add*(mul+1))&mask
  mul=(mul*mul)&mask
  n>>=1
 return out
checks=0
counts={}
with tempfile.TemporaryDirectory(prefix='kru-affine-r95-') as dir:
 dir=Path(dir)
 for width in [32,64]:
  suffix=f'u{width}'
  boundary=[0,1,2,3,7,15,31,32,63,64,127,255,256,65535,(1<<width)-1]
  for part in range(12):
   fixtures=[]
   for j in range(7):
    limit=(1<<width)-1
    n=rng.choice(boundary) if j<3 else rng.getrandbits(width)
    x=rng.getrandbits(width);a=rng.getrandbits(width);b=rng.getrandbits(width)
    expected=ref(x,a,b,n,width)
    fixtures.append(f'    assert_equal(advance({x}{suffix},{a}{suffix},{b}{suffix},{n}{suffix}),{expected}{suffix})')
   source=f'use std::math::{suffix}::affine_advance as advance;\npub fn main()->i32 {{\n'+ '\n'.join(fixtures) +'\n    ret 0\n}\n'
   (dir/'p.kru').write_text(source)
   subprocess.run([str(ROOT/'kru'),'build',str(dir/'p.kru'),str(dir/'p.elf')],cwd=ROOT,check=True,stdout=subprocess.PIPE,stderr=subprocess.PIPE)
   subprocess.run([str(dir/'p.elf')],check=True,stdout=subprocess.PIPE,stderr=subprocess.PIPE)
   checks+=len(fixtures)
  counts[suffix]=12*7
folder=ROOT/'docs/verification/r95';folder.mkdir(exist_ok=True,parents=True)
(folder/'affine-oracle.json').write_text(json.dumps({'full_width_checks':checks,'widths':counts,'source':'independent Python modular reference; execution in native first-party Kru ELF'},indent=2)+'\n')
print('R95 affine oracle PASS',checks,'full-width calls',counts)
