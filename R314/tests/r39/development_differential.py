#!/usr/bin/env python3
"""Development-only independently evaluated source-to-native arithmetic/CFG oracle.
Not part of Kru's native bootstrap or compiler implementation.
"""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess, random, os, json
root=Path(__file__).resolve().parents[2]
rng=random.Random(400025)
MASK=0xffffffff
def i32(v):
    v&=MASK
    return v-0x100000000 if v&0x80000000 else v
cases=192
with TemporaryDirectory(dir=root/'build',prefix='.r40-oracle-') as d:
    d=Path(d)
    for n in range(cases):
        mul=rng.choice([3,5,9,-3,-5,-9,1,2,7,11])
        a=i32(rng.getrandbits(32));b=i32(rng.getrandbits(32))
        loop=rng.randrange(1,36)
        src=f'''fn combine(a:i32,b:i32,c:i32)->i32 {{
  var x := a*{mul}; var y := b+c;
  ret (x ^ y) + (a*b);
}}
pub fn main()->i32 {{
  var a:i32:={a}; var b:i32:={b}; var i:=0;
  while i<{loop} {{
    if (i & 1) == 0 {{ a=combine(a,b,i); }}
    else {{ b=combine(b,a,i); }}
    i=i+1;
  }}
  ret a^b;
}}
'''
        srcpath=d/'test.kru'; binpath=d/'test.elf'; srcpath.write_text(src)
        for i in range(loop):
            if i%2==0:
                x=i32(a*mul);y=i32(b+i)
                a=i32((x^y)+i32(a*b))
            else:
                x=i32(b*mul);y=i32(a+i)
                b=i32((x^y)+i32(b*a))
        want=(a^b)&255
        comp=subprocess.run([str(root/'kru'),'build',str(srcpath),str(binpath)],capture_output=True)
        assert comp.returncode==0,(n,src,comp.stderr.decode(errors='replace'))
        rc=subprocess.run([str(binpath)],capture_output=True,timeout=3)
        assert rc.returncode==want,(n,mul,loop,rc.returncode,want,src)
    print(f'PASS R39: {cases} independently evaluated source/CFG/register/arithmetic executions')
