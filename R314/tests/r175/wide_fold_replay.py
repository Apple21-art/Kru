#!/usr/bin/env python3
"""R175: full-word constant facts + canonical SSA replay regression.

Independent integer oracles, both native build paths and SSA->Machine replay.
No claim of broad optimizer equivalence. All output builds remain native.
"""
from pathlib import Path
import random
import os
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parents[2]
KRU=ROOT/'kru'
RNG=random.Random(0x175B00)
ENV={**os.environ,'PATH':'/nonexistent'}

def command(*args):
    return subprocess.run([str(x) for x in args],capture_output=True,env=ENV,timeout=12)

def test_case(code,expected,paths):
    source,output,ssa,mach,replay=paths
    source.write_text(code)
    blobs=[]
    for action in ('build','fast-build'):
        got=command(KRU,action,source,output)
        assert got.returncode==0,(action,code,got.stderr.decode(errors='replace'))
        result=command(output)
        assert result.returncode==expected,(action,code,expected,result.returncode,result.stderr)
        blobs.append(output.read_bytes())
    assert blobs[0]==blobs[1],('different build paths',code)
    got=command(KRU,'typed-ssa',source,ssa)
    assert got.returncode==0,('typed-ssa',code,got.stderr)
    got=command(KRU,'ssa-machine',ssa,mach)
    assert got.returncode==0,('canonical replay',code,got.stderr)
    got=command(KRU,'machine-build',mach,replay)
    assert got.returncode==0,('machine build',code,got.stderr)
    result=command(replay)
    assert result.returncode==expected,('replay output',code,expected,result.returncode)
    assert replay.read_bytes()==blobs[0],('replay changed native ELF',code)
    return 8

def run():
    checks=0
    with tempfile.TemporaryDirectory(prefix='r175-wide-') as td:
        paths=[Path(td)/n for n in ('case.kru','program','ssa','mach','replayed')]
        fixed=[
            ('fn main()->i32 {if 3<4 {ret 2;} ret 3;}',2),
            ('fn main()->i32 {if 8==7 {ret 2;} ret 3;}',3),
            ('fn main()->i32 {let a:i64=10i64;let b:i64=20i64;ret cast<i32>(a+b);}',30),
            ('fn main()->i32 {let a:i64=20i64;let b:i64=10i64;ret cast<i32>(a-b);}',10),
            ('fn main()->i32 {let a:u64=2147483648u64; if a < 1u64 {ret 6;}ret 9;}',9),
            ('fn main()->i32 {let a:u64=4294967295u64; if a==4294967295u64 {ret 11;}ret 12;}',11),
            ('fn main()->i32 {let a:i64=2147483647i64;let b:i64=1i64;if (a+b)<a {ret 12;}ret 13;}',13),
            ('fn main()->i32 {let a:i32=2147483647;let b:i32=1;let c:=a+b; if cast<i64>(c)<0i64 {ret 17;}ret 19;}',17),
            ('fn main()->i32 {var a:=0;for i in 0..5 {if 3<4 {a+=i;}}ret a;}',10),
            ('fn f(x:i32)->i32 {if 10i64==10i64 {ret x+1;}ret x+2;}fn main()->i32 {ret f(19);}',20),
        ]
        for code,want in fixed:
            checks+=test_case(code,want,paths)
        operators=('<','==','<=','!=','>','>=')
        for t in ('i64','u64'):
            for i in range(105):
                a=RNG.randrange(0,0x7fffffff)
                b=RNG.randrange(0,0x7fffffff)
                op=operators[i%len(operators)]
                condition={'<':a<b,'==':a==b,'<=':a<=b,'!=':a!=b,'>':a>b,'>=':a>=b}[op]
                code=(f'fn main()->i32 {{let a:{t}={a}{t};let b:{t}={b}{t};'
                      f'if a {op} b {{ret 53;}} ret 59;}}')
                checks+=test_case(code,53 if condition else 59,paths)
        for i in range(100):
            t='i64' if i%2 else 'u64'
            a=RNG.randrange(0,15000)
            b=RNG.randrange(0,15000)
            op='+' if i%4 in (0,1) else '-'
            code=f'fn main()->i32 {{let a:{t}={a}{t};let b:{t}={b}{t};ret cast<i32>((a {op} b)&255{t});}}'
            checks+=test_case(code,(a+b if op=='+' else a-b)&255,paths)
    print(f'PASS {checks} R175 paired, canonical-SSA-replay and independent wide-integer checks')

if __name__=='__main__':run()
