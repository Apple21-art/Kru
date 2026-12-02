"""Exact independent Python-oracle tests of compiled first-party Kru modules.
No Python numerical implementation is shipped to Kru programs.
"""
from pathlib import Path
import json, math, random, subprocess, tempfile, unittest
R=Path(__file__).resolve().parents[2]
MAX=(1<<64)-1

def compiled_checks(module, cases, batch=2):
    """Use small main functions to respect the existing global IR budget."""
    src=R/'stdlib/math/disc160'/f'{module}.kru'
    assert src.is_file(), f'missing first-party Kru module: {src}'
    with tempfile.TemporaryDirectory(prefix='kru-disc160-') as td:
        d=Path(td)
        for start in range(0,len(cases),batch):
            group=cases[start:start+batch]
            lines=[f'use std::math::disc160::{module} as m;', 'pub fn main()->i32 {']
            for fn,args,want in group:
                args=','.join(f'{x}u64' for x in args)
                lines.append(f'assert_equal(m::{fn}({args}),{want}u64)')
            lines.append('ret 0 }')
            p=d/'test.kru'; p.write_text('\n'.join(lines)+'\n')
            out=d/'test'
            c=subprocess.run([R/'kru','fast-build',p,out],capture_output=True,timeout=20)
            if c.returncode:
                raise AssertionError(f'compile {module} batch {start}: {c.stderr.decode()}\n{p.read_text()}')
            c=subprocess.run([out],capture_output=True,timeout=10)
            if c.returncode:
                fail=R/'evidence/r160/discrete';fail.mkdir(parents=True,exist_ok=True)
                (fail/f'{module}-failure.kru').write_text(p.read_text())
                raise AssertionError(f'execute {module} batch {start}: status {c.returncode}: {c.stderr.decode()}\n{p.read_text()}')

class Discrete(unittest.TestCase):
    def test_standard_isqrt_matches_exact_python(self):
        # Exercise the public std::math::u64::isqrt API via its compiled helper.
        import ctypes as C, mmap, struct
        rng=random.Random(16003)
        with tempfile.TemporaryDirectory() as td:
            d=Path(td);p=d/'sqrt.kru';out=d/'sqrt.elf'
            p.write_text('use std::math::u64::isqrt as root;\npub fn main(x:u64)->u64{ret root(x)}\n')
            subprocess.run([R/'kru','fast-build',p,out],check=True,capture_output=True)
            b=out.read_bytes();off=0x209+struct.unpack_from('<i',b,0x205)[0]
            mem=mmap.mmap(-1,len(b),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC);mem.write(b)
            f=C.CFUNCTYPE(C.c_uint64,C.c_uint64)(C.addressof(C.c_char.from_buffer(mem))+off)
            xs=[0,1,MAX]+[rng.getrandbits(64) for _ in range(8192)]
            for k in range(64):
                x=(1<<k);xs.extend([x-1,x,min(MAX,x+1)])
            for x in xs:self.assertEqual(f(x),math.isqrt(x),x)
            mem.close()

    def test_modular_full_width_and_nonunits(self):
        rng=random.Random(16001);cases=[]
        mods=[0,1,2,3,17,1<<63,(1<<64)-59,MAX]
        for m in mods:
            for a,b in [(0,0),(MAX,MAX),(MAX,1),(1,MAX),(m//2,m//2)]+[(rng.getrandbits(64),rng.getrandbits(64)) for _ in range(4)]:
                for f,z in [('add', (a+b)%m if m else 0),('sub',(a-b)%m if m else 0),('mul',(a*b)%m if m else 0),('pow',pow(a,b,m) if m else 0)]:
                    cases.append((f,(a,b,m),z))
            for a in [0,1,2,3,17,MAX,rng.getrandbits(64)]:
                try:z=pow(a,-1,m) if m else 0
                except ValueError:z=0
                cases.append(('inverse',(a,m),z))
        compiled_checks('mod',cases)
    def test_integer_algorithms_edges(self):
        rng=random.Random(16002);cases=[]
        values=[0,1,2,3,4,15,16,17,(1<<32)-1,1<<32,(1<<63)-1,1<<63,MAX]
        values += [rng.getrandbits(64) for _ in range(30)]
        for a in values:
            cases.extend([('isqrt',(a,),math.isqrt(a)),('is_square',(a,),int(math.isqrt(a)**2==a)),('floor_log2',(a,),a.bit_length()-1 if a else 64)])
            for b in [0,1,3,MAX]:
                g=math.gcd(a,b);l=a//g*b if g else 0
                cases.extend([('gcd',(a,b),g),('lcm',(a,b),l if l<=MAX else 0),('ceil_div',(a,b),(a//b+bool(a%b)) if b else 0)])
        compiled_checks('int',cases)
    def test_combinatorics_exact_or_overflow(self):
        cases=[]
        for n in [0,1,2,3,10,20,21,40,66,67,93,94,MAX]:
            cases.append(('factorial',(n,),math.factorial(n) if n<=20 else 0))
            f,g=0,1
            for _ in range(n if n<=93 else 0):f,g=g,f+g
            cases.append(('fibonacci',(n,),f if n<=93 else 0))
        for n,k in [(0,0),(0,1),(5,2),(5,9),(20,10),(66,33),(67,33),(MAX,0),(MAX,1),(MAX,2),(100,98),(30,3)]:
            z=math.comb(n,k) if k<=n and (n<1000 or k<=2) else 0
            cases.append(('binomial',(n,k),z if z<=MAX else 0))
            z=math.perm(n,k) if k<=n and (n<1000 or k<=2) else 0
            cases.append(('permute',(n,k),z if z<=MAX else 0))
        for n in [0,1,2,3,10,30,35,36,37,MAX]:
            z=math.comb(2*n,n)//(n+1) if n<=36 else 0
            cases.append(('catalan',(n,),z if z<=MAX else 0))
        compiled_checks('comb',cases,batch=2)
    def test_deterministic_u64_primality(self):
        # Includes strong pseudoprimes defeating common short witness lists.
        prime=[2,3,5,17,97,65537,4294967291,2305843009213693951,18446744073709551557]
        composite=[0,1,4,9,25,341,561,1105,1729,3215031751,341550071728321,3825123056546413051,MAX,1<<63]
        cases=[('is_prime',(n,),1) for n in prime]+[('is_prime',(n,),0) for n in composite]
        cases += [('is_prime',(n,),int(n>=2 and all(n%d for d in range(2,math.isqrt(n)+1)))) for n in range(120)]
        compiled_checks('prime',cases,batch=1)
    def test_divisor_functions(self):
        cases=[]
        for n in [0,1,2,3,4,6,12,36,97,360,65536,99991]:
            divisors=[d for d in range(1,n+1) if n%d==0] if n else []
            cases += [('count',(n,),len(divisors)),('totient',(n,),sum(math.gcd(i,n)==1 for i in range(1,n+1)) if n else 0),('mobius',(n,),self.mobius(n))]
        compiled_checks('factor',cases)
    @staticmethod
    def mobius(n):
        if n==0:return 0
        p=2;mu=1
        while p*p<=n:
            if n%p==0:
                n//=p;mu=-mu
                if n%p==0:return 1
            p+=1
        if n>1:mu=-mu
        return mu+1 # encodes -1/0/1 as 0/1/2 for unsigned API

if __name__=='__main__':unittest.main()
