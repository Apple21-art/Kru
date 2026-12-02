#!/usr/bin/env python3
"""R171: bounded inliner rescue and exact new freestanding arithmetic APIs.

Production compiler paths are exercised with PATH=/nonexistent, without
GNU toolchain dependencies. Binutils are only used for the optional ABI oracle.
"""
from pathlib import Path
import ctypes as C
import math
import os
import random
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
KRU = ROOT / 'kru'
MOD = ROOT / 'runtime/modword170/modword170.o'
U64 = (1 << 64) - 1
U = C.c_uint64
ENV = dict(os.environ, PATH='/nonexistent')


def native_compiler():
    count = 0
    with tempfile.TemporaryDirectory(prefix='r171-source-') as td:
        p = Path(td)
        src, out = p/'source.kru', p/'program'
        for n in (1, 10, 14, 22, 26, 30, 34, 38, 42, 50):
            source = (
                'fn f(x:i32)->i32 { let a := x*3; let b := a+5; '
                'let c := b*2; ret c+x }\n'
                'fn main()->i32 { var s := 0; '
                + 's = s + f(1);' * n + ' ret s }\n'
            )
            src.write_text(source)
            binaries = []
            for command in ('build', 'fast-build'):
                r = subprocess.run([str(KRU), command, str(src), str(out)],
                                   env=ENV, capture_output=True, timeout=15)
                assert r.returncode == 0, (n, command, r.stderr)
                assert out.exists(), (n, command)
                assert subprocess.run([str(out)], env=ENV, timeout=5).returncode == (17*n) % 256
                binaries.append(out.read_bytes())
                count += 1
            assert binaries[0] == binaries[1], f'{n} calls: build paths emitted different ELFs'
        # R174: local constant folding rescues the old 90-constant-addition
        # limit fixture; it must run correctly, not be rejected just because
        # R171 expected a failure. The dynamic expression is the real cap.
        src.write_text('fn main()->i32 { var s := 0; '+ 's=s+1;' * 90+' ret s }')
        r = subprocess.run([str(KRU), 'fast-build', str(src), str(out)],
                           env=ENV, capture_output=True, timeout=15)
        assert r.returncode == 0, r.stderr
        assert subprocess.run([str(out)], env=ENV, timeout=5).returncode == 90
        count += 1
        src.write_text('fn main(argc:i32)->i32 { var s := argc; '+ 's=s+argc;' * 130+' ret s }')
        r = subprocess.run([str(KRU), 'fast-build', str(src), str(out)],
                           env=ENV, capture_output=True, timeout=15)
        assert r.returncode != 0 and b'capacity' in r.stderr, r.stderr
        count += 1
    return count


def exact_math():
    rng = random.Random(0x171570)
    with tempfile.TemporaryDirectory(prefix='r171-native-') as td:
        so = Path(td)/'modword171.so'
        subprocess.run(['ld', '-shared', '-z', 'noexecstack', '-o', str(so), str(MOD)], check=True)
        lib = C.CDLL(str(so))
        wide = lib.kru_u64_mulwide171
        wide.argtypes = [U,U,C.POINTER(U),C.POINTER(U)]
        wide.restype = C.c_int
        isprime = lib.kru_u64_isprime171
        isprime.argtypes = [U]
        isprime.restype = U
        checks = 0
        for i in range(45000):
            a = rng.getrandbits(64)
            b = rng.getrandbits(64)
            if i < 64:
                a, b = (1 << i) if i < 64 else 0, U64
            lo, hi = U(U64), U(U64)
            assert wide(a,b,C.byref(lo),C.byref(hi)) == 0
            assert ((hi.value << 64) | lo.value) == a*b
            checks += 1
        for a,b in ((0,0),(1,U64),(U64,U64),(1<<63,2),(1<<63,1<<63)):
            lo,hi = U(123),U(234)
            assert wide(a,b,C.byref(lo),C.byref(hi)) == 0
            assert (hi.value<<64)|lo.value == a*b
            checks += 1
        unchanged = U(4711)
        assert wide(1,2,C.byref(unchanged),C.byref(unchanged)) == -22 and unchanged.value == 4711
        assert wide(1,2,None,C.byref(unchanged)) == -22 and unchanged.value == 4711
        assert wide(1,2,C.byref(unchanged),None) == -22 and unchanged.value == 4711
        checks += 3
        ceiling = 120000
        sieve = bytearray(b'\1') * (ceiling + 1)
        sieve[0:2] = b'\0\0'
        for k in range(2,math.isqrt(ceiling)+1):
            if sieve[k]:
                sieve[k*k::k] = b'\0' * len(sieve[k*k::k])
        for n in range(ceiling+1):
            assert isprime(n) == sieve[n], ('isprime',n,isprime(n),sieve[n])
            checks += 1
        # Known strong pseudoprimes and 64-bit boundaries.
        for n,answer in (
            (341550071728321,0),(3825123056546413051,0),
            (18446744073709551615,0),(18446744073709551557,1),
            (18446744073709551533,1),(2305843009213693951,1),
            (2305843009213693953,0),(4294967291,1),
        ):
            assert isprime(n) == answer,(n,isprime(n),answer)
            checks += 1
        return checks


def pinned_object():
    with tempfile.TemporaryDirectory(prefix='r171-pin-') as td:
        object_path = Path(td)/'pinned.o'
        r = subprocess.run([str(KRU),'runtime','object','modword170',str(object_path)],
                           capture_output=True,env=ENV,timeout=15)
        assert r.returncode == 0, r.stderr
        assert object_path.read_bytes() == MOD.read_bytes(), 'pinned object differs from source ledger'
    return 1


if __name__=='__main__':
    a = native_compiler()
    b = exact_math()
    c = pinned_object()
    print(f'PASS {a} source/ELF, {b} independent arithmetic, {c} authenticated object checks')
