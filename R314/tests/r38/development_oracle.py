#!/usr/bin/env python3
"""Optional independent i32 arithmetic oracle; not used by Kru bootstrap."""
import pathlib
import random
import subprocess
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[2]
subprocess.run([ROOT/'kru', 'native-bootstrap'], check=True, stdout=subprocess.DEVNULL)
STAGES = ROOT/'build/bootstrap'
FRONT = STAGES/'kru-source37.elf'
SSA = STAGES/'kru-ssa37.elf'
MACHINE = STAGES/'kru-machine37.elf'
OPERATORS = ['/', '%', '&', '^', '|', '<<', '>>', '+', '-', '*', '==', '!=', '<', '<=', '>', '>=']
VALUES = [-2**31,-65536,-1001,-71,-33,-32,-2,-1,0,1,2,3,5,8,31,32,33,121,1024,2**31-1]

def signed(value):
    return (value+2**31) % 2**32 - 2**31

def oracle(a,b,op):
    if op in ('/','%'):
        if b==0 or (a==-2**31 and b==-1):
            return 101
        q=(abs(a)//abs(b)) * (1 if (a>=0)==(b>=0) else -1)
        return signed(q if op=='/' else (a-q*b)) & 255
    if op in ('<<','>>'):
        if b<0 or b>=32:
            return 101
        return signed(a<<b if op=='<<' else a>>b) & 255
    return {
        '&':lambda:a&b, '^':lambda:a^b, '|':lambda:a|b,
        '+':lambda:a+b, '-':lambda:a-b, '*':lambda:a*b,
        '==':lambda:int(a==b), '!=':lambda:int(a!=b),
        '<':lambda:int(a<b), '<=':lambda:int(a<=b),
        '>':lambda:int(a>b), '>=':lambda:int(a>=b),
    }[op]() & 255

rng=random.Random(3344)
checks=0
with tempfile.TemporaryDirectory() as d:
    dest=pathlib.Path(d)/'test.elf'
    for op in OPERATORS:
        for i in range(28):
            a=rng.choice(VALUES) if i%2 else rng.randrange(-2**31,2**31)
            b=rng.choice(VALUES) if i%3 else rng.randrange(-50,50)
            if op in ('<<','>>'):
                b=rng.choice([-1,0,1,8,16,31,32,33,50])
            source=f'fn f(a:i32,b:i32)->i32{{ret a {op} b;}}\npub fn main()->i32{{ret f({a},{b});}}\n'.encode()
            hir=subprocess.run([str(FRONT)],input=source,capture_output=True,check=True).stdout
            ssa=subprocess.run([str(SSA)],input=hir,capture_output=True,check=True).stdout
            mach=subprocess.run([str(SSA)],input=ssa,capture_output=True,check=True).stdout
            elf=subprocess.run([str(MACHINE)],input=mach,capture_output=True,check=True).stdout
            dest.write_bytes(elf)
            dest.chmod(0o755)
            rc=subprocess.run([str(dest)],capture_output=True).returncode
            expected=oracle(a,b,op)
            if rc!=expected:
                raise AssertionError((a,op,b,'expected',expected,'got',rc))
            checks+=1
print(f'R38 arithmetic differential PASS: {checks} independent signed i32 execution cases')
