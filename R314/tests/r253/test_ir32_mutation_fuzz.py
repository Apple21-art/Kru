#!/usr/bin/env python3
"""Deterministic defensive IR32 mutation corpus. Host test only.

Mutations are *not all invalid programs*: semantic changes may still be legal.
Assertions ensure no compiler crash/hang, and only successful verifications
publish executables. No arbitrary mutated program is executed by this test.
"""
from pathlib import Path
import tempfile, random, subprocess, hashlib, struct
ROOT=Path(__file__).resolve().parents[2]
KRU=ROOT/'kru'

def run(*argv, timeout=5):
    return subprocess.run([str(x) for x in argv],cwd=ROOT,input=b'',capture_output=True,timeout=timeout)

def base(d,name,src):
    f=d/(name+'.kru');m=d/(name+'.ssa');r=d/(name+'.ir32')
    f.write_text(src)
    for args in ((KRU,'emit-ssa-machine',f,m),(KRU,'emit-ir32',m,r)):
        p=run(*args);assert p.returncode==0,(name,p.stderr)
    assert r.read_bytes().startswith(b'KRMIR242')
    return r.read_bytes()

def mutate(rng,data,i):
    b=bytearray(data)
    mode=i%9
    if mode==0:
        for _ in range(1+rng.randrange(5)):
            pos=rng.randrange(len(b));b[pos]^=1<<rng.randrange(8)
    elif mode==1:
        for _ in range(1+rng.randrange(5)):
            pos=rng.randrange(len(b));b[pos]=rng.randrange(256)
    elif mode==2:
        b=b[:rng.randrange(len(b)+1)]
    elif mode==3:
        b.extend(rng.randbytes(rng.randrange(1,33)))
    elif mode==4:
        pos=rng.randrange(len(b));b[pos:pos]=rng.randbytes(rng.randrange(1,17))
    elif mode==5:
        pos=rng.randrange(len(b));del b[pos:pos+rng.randrange(1,17)]
    elif mode==6:
        pos=rng.randrange(len(b));b[pos:pos+4]=rng.choice((0,1,0x7fffffff,0x80000000,0xffffffff,65535)).to_bytes(4,'little')
    elif mode==7:
        pos=rng.randrange(len(b));b[pos:pos+2]=rng.choice((0,1,255,65535,32768)).to_bytes(2,'little')
    else:
        pos=rng.randrange(len(b));n=min(len(b)-pos,rng.randrange(1,10));b[pos:pos+n]=rng.randbytes(n)
    return bytes(b)

def main():
    rng=random.Random(25325732)
    with tempfile.TemporaryDirectory(prefix='kru-r253-ir32-fuzz-') as t:
        d=Path(t)
        corpus=[
            base(d,'integer','fn main()->i32 {ret 7;}\n'),
            base(d,'branch','fn f(n:i32)->i32 {var x:i32=2;if n<3 {x=x+4;} else {x=x+1;}ret x;}\nfn main()->i32 {ret f(1);}\n'),
            base(d,'console','fn main()->i32 {puts("literal\\nwith\\0NUL");ret 0;}\n'),
            base(d,'buffer','fn main()->i32 {var b:buffer=buf(9);set(b,3,99);var v:buffer=subbuf(b,3,2);ret get(v,0);}\n'),
            base(d,'float','fn a(x:f64)->f64 {ret sqrt64(x);}fn main()->i32 {ret a(float64(9))==float64(3);}\n'),
        ]
        f=d/'mutated.ir32';o=d/'mutated.elf'
        passed={'accepted':0,'rejected':0,'crash':0,'timeout':0}
        for i in range(3200):
            base_data=corpus[rng.randrange(len(corpus))]
            data=mutate(rng,base_data,i)
            f.write_bytes(data);o.unlink(missing_ok=True)
            try:p=run(KRU,'wide-native',f,o,timeout=2)
            except subprocess.TimeoutExpired:
                passed['timeout']+=1
                raise AssertionError(('compiler hang',i,hashlib.sha256(data).hexdigest()))
            assert p.returncode>=0,(i,'compiler signal',p.returncode,hashlib.sha256(data).hexdigest())
            if p.returncode==0:
                assert o.exists() and o.read_bytes().startswith(b'\x7fELF'),(i,'invalid publication')
                passed['accepted']+=1
            else:
                assert not o.exists(),(i,'unsafe partial publication',p.stderr[-200:])
                passed['rejected']+=1
        print('R253 IR32 PACKET MUTATION PASS',passed,'total',sum(passed.values()))

if __name__=='__main__':main()
