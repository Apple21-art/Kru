#!/usr/bin/env python3
"""R293: unchanged stable `build` must emit byte-identical programs to R284.

The old immutable compiler generation is packaged in the working kit.
"""
from pathlib import Path
import random, subprocess, tempfile
ROOT=Path(__file__).resolve().parents[2]
OLD_RELEASES=sorted((ROOT/'.kru-releases').glob('r284-*'))
assert len(OLD_RELEASES)==1, 'expected exactly one retained R284 generation'
OLD=OLD_RELEASES[0]/'kru'
NEW=ROOT/'.kru-current/kru'
COUNT=0
rng=random.Random(293)

def test(d,name,code,expected):
 global COUNT
 s=d/(name+'.kru');s.write_text(code)
 images=[]
 for tag,compiler in (('old',OLD),('new',NEW)):
  out=d/f'{name}-{tag}.elf'
  p=subprocess.run([compiler,'build',s,out],capture_output=True,timeout=15)
  assert p.returncode==0,(name,tag,p.stderr[-300:])
  x=subprocess.run([out],capture_output=True,timeout=5)
  assert (x.returncode,x.stdout)==(expected,b''),(name,tag,x.returncode,x.stdout,expected)
  images.append(out.read_bytes());COUNT+=2
 assert images[0]==images[1],(name,'changed stable build image')
 COUNT+=1

with tempfile.TemporaryDirectory(prefix='kru-r293-legacy-parity-') as t:
 d=Path(t)
 for i in range(120):
  a=rng.randrange(0,50);n=rng.randrange(0,16);step=rng.randrange(1,9);v=a+n*step
  code=f'fn main()->i32{{var x:i32={a};for i in 0..{n}{{x=x+{step};}}ret x;}}\n'
  test(d,f'loop_{i}',code,v%256)
 test(d,'owner','fn make()->own buffer{own b:buffer=buf(4);b[0]=73;ret moveown(b);}\n'+
      'fn main()->i32{own v:buffer=make();ret v[0];}\n',73)
 test(d,'float','fn main()->i32{let x:f64=sqrt64(float64(81));if x==float64(9){ret 87;}ret 0;}\n',87)
 print('R293 mature compiler byte-parity:',COUNT,'compilation, execution and ELF assertions passed')
