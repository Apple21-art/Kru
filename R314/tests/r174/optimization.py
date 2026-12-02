#!/usr/bin/env python3
"""R174 production constant-fold/edge-specialization semantic, trap, and identity gate."""
import os
from pathlib import Path
import random
import struct
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parents[2]
KRU=ROOT/'kru'
ENV={**os.environ, 'PATH':'/nonexistent'}
RNG=random.Random(0x174FAB)

def invoke(*argv,timeout=10):
    return subprocess.run([str(x) for x in argv],env=ENV,capture_output=True,timeout=timeout)

def records(blob):
    p=blob.find(b'KRHIR059')
    assert p>=0,('no embedded typed HIR',blob[:12])
    f,n=struct.unpack_from('<II',blob,p+8)
    start=p+16+8*f
    return [tuple(blob[start+8*i:start+8*i+4])+(struct.unpack_from('<I',blob,start+8*i+4)[0],) for i in range(n)]

FIXTURES=[
    ('const arithmetic', 'fn main()->i32 {let a:=100; let b:=20; ret a+b;}',120),
    ('mixed arithmetic', 'fn main()->i32 {let a:=7;let b:=5;ret ((a*b)+2)*3;}',111),
    ('xor', 'fn main()->i32 {let a:=122; let b:=99; ret a^b;}', 122^99),
    ('and', 'fn main()->i32 {let a:=131; let b:=31; ret a&b;}',131&31),
    ('or', 'fn main()->i32 {let a:=50;let b:=13;ret a|b;}',50|13),
    ('signed less true', 'fn main()->i32 {if -7 < 2 {ret 7;} ret 8;}',7),
    ('signed less false', 'fn main()->i32 {if 17 < -2 {ret 7;} ret 8;}',8),
    ('equal true', 'fn main()->i32 {if 17==17 {ret 7;} ret 8;}',7),
    ('equal false', 'fn main()->i32 {if 17==18 {ret 7;} ret 8;}',8),
    ('not equal', 'fn main()->i32 {if 17!=18 {ret 7;} ret 8;}',7),
    ('less-or-equal', 'fn main()->i32 {if 17<=18 {ret 7;} ret 8;}',7),
    ('greater-or-equal', 'fn main()->i32 {if 17>=18 {ret 7;} ret 8;}',8),
    ('join left', 'fn f(n:i32)->i32 {var a:=10;if n>0 {a=1;}ret a*3;}fn main()->i32 {ret f(5);}',3),
    ('join right', 'fn f(n:i32)->i32 {var a:=10;if n>0 {a=1;}ret a*3;}fn main()->i32 {ret f(-5);}',30),
    ('loop back edge', 'fn main()->i32 {var a:=5;for i in 0..4 {a+=i;}ret a;}',11),
    ('loop mutation', 'fn main()->i32 {var a:=5;var b:=0;while b<4 {a+=b;b+=1;}ret a;}',11),
    ('unselected trap', 'fn main()->i32 {if 1==2 {let x:=5/0;ret x;}ret 13;}',13),
    ('trap before branch', 'fn main()->i32 {let bad:=5/0; if 1==1 {ret 9;}ret bad;}',101),
    ('trap in selected branch', 'fn main()->i32 {if 1==1 {ret 5/0;}ret 0;}',101),
    ('divide-by-zero not constant folded', 'fn main()->i32 {let x:=0;ret 10/x;}',101),
    ('narrow u64 untouched', 'fn main()->i32 {let a:=10000000000u64;let b:=3000000000u64;ret cast<i32>((a+b)%256u64);}', (10000000000+3000000000)%256),
    ('signed overflow wraps', 'fn main()->i32 {let a:=2147483647;let b:=1;let c:=a+b;if c<0 {ret 42;}ret 43;}',42),
    ('negative result', 'fn main()->i32 {let a:=1;let b:=2;let c:=a-b;if c<0 {ret 1;}ret 2;}',1),
    ('fullwidth multiply truncation', 'fn main()->i32 {let a:=65536;let b:=65536;let c:=a*b;ret cast<i32>(cast<i64>(c));}',0),
    ('signed width conversion', 'fn main()->i32 {let a:=2147483647;let b:=1;ret cast<i32>(cast<i64>(a+b));}',0),
    ('u32 fullwidth product', 'fn main()->i32 {let a:u32=4294967295u32;let b:u32=2u32;let c:=a*b;ret cast<i32>(c&255u32);}',254),
    ('large constants capacity rescue', 'fn main()->i32 {var a:=0;'+('a=a+1;'*90)+'ret a;}',90),
]

def main():
    checks=0
    with tempfile.TemporaryDirectory(prefix='r174-') as td:
        src=Path(td)/'case.kru'; exe=Path(td)/'prog'; hir=Path(td)/'hir'; ssa=Path(td)/'ssa'
        for name,code,want in FIXTURES:
            src.write_text(code)
            binaries=[]
            for cmd in ('build','fast-build'):
                r=invoke(KRU,cmd,src,exe)
                assert r.returncode==0,(name,cmd,r.stderr)
                out=invoke(exe)
                assert out.returncode==want,(name,cmd,want,out.returncode,out.stderr)
                binaries.append(exe.read_bytes());checks+=1
            assert binaries[0]==binaries[1],(name,'build versus fast-build ELF differed');checks+=1
        # Proof that each new transformation is present in the emitted typed SSA.
        for name,code,oldop,newop in [
            ('constant add','fn main()->i32 {let a:=100;let b:=20;ret a+b;}',15,1),
            ('constant compare+branch','fn main()->i32 {if 3<4 {ret 7;}ret 8;}',8,7),
        ]:
            src.write_text(code)
            assert invoke(KRU,'typed-hir',src,hir).returncode==0
            assert invoke(KRU,'typed-ssa',src,ssa).returncode==0
            before=records(hir.read_bytes())
            after=records(ssa.read_bytes())
            assert len(before)==len(after),(name,'unexpected record growth')
            assert sum(r[0]==oldop for r in after)<sum(r[0]==oldop for r in before),(name,before,after)
            assert sum(r[0]==newop for r in after)>sum(r[0]==newop for r in before),(name,before,after)
            checks+=2
        # Deterministic independent modular arithmetic oracle. Each generated
        # expression is evaluated in mathematical integers then masked to u32.
        ops=['+','-','*','&','|','^']
        for i in range(240):
            a=RNG.randint(-250000,250000)
            b=RNG.randint(-250000,250000)
            op=ops[i%len(ops)]
            x={'+' : lambda:a+b, '-' : lambda:a-b, '*' : lambda:a*b,
               '&':lambda:a&b, '|':lambda:a|b, '^':lambda:a^b}[op]()
            want=x&255
            code=f'fn main()->i32 {{let a: i32 = {a};let b:i32={b};ret (a {op} b)&255;}}'
            src.write_text(code)
            for cmd in ('build','fast-build'):
                r=invoke(KRU,cmd,src,exe)
                assert r.returncode==0,(i,cmd,code,r.stderr)
                out=invoke(exe)
                assert out.returncode==want,(i,cmd,code,want,out.returncode)
                checks+=1
        # Exercise signed comparisons with constant and parameter operands.
        for i in range(200):
            a=RNG.randint(-32767,32767)
            b=RNG.randint(-32767,32767)
            choose=('<','==','<=','!=','>','>=')[i%6]
            truth={'<':a<b,'==':a==b,'<=':a<=b,'!=':a!=b,'>':a>b,'>=':a>=b}[choose]
            code=f'fn main()->i32 {{let a: i32 = {a};let b: i32 = {b};if a {choose} b {{ret 71;}} ret 72;}}'
            src.write_text(code)
            for cmd in ('build','fast-build'):
                r=invoke(KRU,cmd,src,exe)
                assert r.returncode==0,(i,cmd,r.stderr)
                out=invoke(exe)
                assert out.returncode==(71 if truth else 72),(i,cmd,code,out.returncode)
                checks+=1
    print(f'PASS {checks} optimizer witnesses, paired executable tests and independent arithmetic/branch oracles')

if __name__=='__main__':main()
