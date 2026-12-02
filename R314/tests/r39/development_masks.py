#!/usr/bin/env python3
"""Development-only independently computed bit-mask/branch fusion oracle."""
from pathlib import Path
from tempfile import TemporaryDirectory
import random, subprocess
root=Path(__file__).resolve().parents[2]
rng=random.Random(390425)
def signed32(x):
 x&=0xffffffff
 return x-0x100000000 if x>=0x80000000 else x
with TemporaryDirectory(dir=root/'build',prefix='.r39-mask-') as d:
    d=Path(d)
    for n in range(96):
        mask=1 << rng.randrange(32)
        x=signed32(rng.getrandbits(32))
        if n%3==0: x=signed32((x & (~mask)) | mask)
        elif n%3==1: x=signed32(x & (~mask))
        if n%11==0: match=signed32((mask ^ 3) & 0xffffffff)
        else:match=signed32(mask)
        src=f'fn maskprobe(x:i32)->i32{{ if (x & {signed32(mask)}) == {match} {{ret 17;}}else{{ret 39;}}}} pub fn main()->i32{{ret maskprobe({x});}}\n'
        p=d/'a.kru';p.write_text(src)
        exe=d/'a.elf'
        cmd=subprocess.run([str(root/'kru'),'build',str(p),str(exe)],capture_output=True,timeout=5)
        assert cmd.returncode==0,(n,src,cmd.stderr)
        actual=subprocess.run([str(exe)],capture_output=True,timeout=2).returncode
        expected=17 if signed32(x & mask)==match else 39
        assert actual==expected,(n,mask,x,match,actual,expected)
        if n%16==0:print(f"mask cases completed: {n+1}",flush=True)
    print('PASS R39: 96 randomized single-bit tests, masks incl bit31, mismatch fallbacks')
