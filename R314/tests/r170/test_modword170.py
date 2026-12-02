#!/usr/bin/env python3
"""Exact numerical oracle and fail-closed ABI tests, no C/LLVM in Kru runtime.
Requires prebuilt developer object (see runtime/modword170/README.md).
"""
import ctypes as C
from pathlib import Path
import math
import random
import subprocess
import sys
import tempfile
ROOT=Path(__file__).resolve().parents[2]
MOD=ROOT/'runtime/modword170'
U=C.c_uint64
P=C.POINTER(U)
U64=(1<<64)-1

def main():
    with tempfile.TemporaryDirectory() as tmp:
        obj=Path(tmp)/'modword.o'
        so=Path(tmp)/'modword.so'
        subprocess.run(['as','--64','-o',str(obj),str(MOD/'modword170.S')],check=True)
        subprocess.run(['ld','-shared','-z','noexecstack','-o',str(so),str(obj)],check=True)
        lib=C.CDLL(str(so))
        def fn(name,types,ret=C.c_int):
            f=getattr(lib,'kru_u64_'+name+'170');f.argtypes=types;f.restype=ret;return f
        mul=fn('mulmod',[U,U,U,P]);pw=fn('powmod',[U,U,U,P])
        add=fn('addmod_reduced',[U,U,U,P]);sub=fn('submod_reduced',[U,U,U,P])
        div=fn('divrem',[U,U,P,P]);gcd=fn('gcd',[U,U],U);isqrt=fn('isqrt',[U],U)
        cases=[0,1,2,3,7,17,255,256,65535,2**32-1,2**32,2**63-1,2**63,2**64-2,U64]
        rng=random.Random(0x170A11)
        good=0
        for _ in range(40000):
            a=rng.getrandbits(64) if _%9 else cases[_%len(cases)]
            b=rng.getrandbits(64) if _%11 else cases[_%len(cases)]
            m=rng.getrandbits(64) if _%13 else cases[_%len(cases)]
            v=U(0xABADCAFE01234567)
            if m==0:
                assert mul(a,b,m,C.byref(v))==-22 and v.value==0xABADCAFE01234567
            else:
                assert mul(a,b,m,C.byref(v))==0
                assert v.value==(a*b)%m,(hex(a),hex(b),hex(m),hex(v.value))
            good+=1
        for _ in range(3500):
            a=rng.getrandbits(64);b=rng.getrandbits(64)
            m=(cases[_%len(cases)] if _%7==0 else rng.getrandbits(64))
            exponent=(cases[_%len(cases)] if _%6==0 else rng.getrandbits(64))
            v=U(U64)
            if not m:
                assert pw(a,exponent,m,C.byref(v))==-22 and v.value==U64
            else:
                assert pw(a,exponent,m,C.byref(v))==0
                assert v.value==pow(a,exponent,m),(a,exponent,m,v.value)
            good+=1
        for _ in range(15000):
            m=rng.getrandbits(64)|1
            a=rng.randrange(m);b=rng.randrange(m)
            v=U(U64)
            assert add(a,b,m,C.byref(v))==0 and v.value==(a+b)%m
            assert sub(a,b,m,C.byref(v))==0 and v.value==(a-b)%m
            good+=2
        for _ in range(10000):
            a=rng.getrandbits(64);b=rng.getrandbits(64)
            q=U(U64);r=U(U64)
            assert gcd(a,b)==math.gcd(a,b)
            assert isqrt(a)==math.isqrt(a)
            if b:
                assert div(a,b,C.byref(q),C.byref(r))==0
                assert q.value==a//b and r.value==a%b
            else:
                assert div(a,b,C.byref(q),C.byref(r))==-22
                assert q.value==U64 and r.value==U64
            good+=3
        for a in cases:
            for b in cases:
                m=U64
                v=U(3)
                assert mul(a,b,m,C.byref(v))==0 and v.value==(a*b)%m
                good+=1
        for m in [0,1,2,U64]:
            v=U(117)
            assert mul(1,2,m,None)==-22
            assert pw(1,2,m,None)==-22
            assert add(1,2,m,None)==-22
            assert sub(1,2,m,None)==-22
            assert div(1,2,None,C.byref(v))==-22
            assert div(1,2,C.byref(v),C.byref(v))==-22 and v.value==117
            assert add(m,0,m,C.byref(v))==-22 and v.value==117
            good+=7
        print('PASS',good,'exact numerical/ABI assertions (Python bignum oracle),',obj.stat().st_size,'bytes relocatable object')

if __name__=='__main__':
    try:main()
    except Exception as e:print('FAIL',e,file=sys.stderr);raise
