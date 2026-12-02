#!/usr/bin/env python3
"""Source-level ABI aliases and bounded implicit return regression checks."""
from pathlib import Path
import tempfile, subprocess, os
ROOT=Path(__file__).resolve().parents[2];KRU=ROOT/'kru'; ENV={**os.environ,'PATH':'/nonexistent'}
CASES=[
    ('bare main', 'fn main() {}',0),
    ('bare helper', 'fn helper() { let x:=7; } fn main()->i32 {ret helper()}',0),
    ('bare helper after main', 'fn main()->i32 {ret helper()} fn helper(){let x:=7;}',0),
    ('bare main early return', 'fn main() {ret 3}',3),
    ('bare nested fallback', 'fn f(x:i32) {if x {ret 9;}} fn main()->i32 {ret f(0)}',0),
    ('bare explicit', 'fn helper() { ret 17; } fn main()->i32 {ret helper()}',17),
    ('bare branch', 'fn helper(x:i32) { if x { ret 41; } } fn main()->i32 {ret helper(0)+helper(1)}',41),
    ('isize ABI', 'fn plus(x:isize, y:isize)->isize {ret x+y} fn main()->i32 {let a:isize = 20; let b:isize = 3; let z:isize = plus(a,b); ret cast<i32>(z)}',23),
    ('usize ABI', 'fn plus(x:usize, y:usize)->usize {ret x+y} fn main()->i32 {let a:usize = 20; let b:usize = 3; let z:usize = plus(a,b); ret cast<i32>(z)}',23),
    ('nominal isize', 'struct Wrap {x:isize} fn unwrap(p:Wrap)->isize { ret p.x; } fn main()->i32 { let p := Wrap {x:39}; ret cast<i32>(unwrap(p)) }',39),
    ('nominal usize', 'struct Wrap {x:usize} fn unwrap(p:Wrap)->usize { ret p.x; } fn main()->i32 { let p := Wrap {x:39}; ret cast<i32>(unwrap(p)) }',39),
]
BAD=[('explicit missing', 'fn f()->i32 {} fn main()->i32 {ret 0}',b'not all control-flow paths return'),
     ('bare wrong return type','fn f() { ret 18446744073709551615u64; } fn main()->i32 {ret f()}',b'return type')]

def main():
    checks=0
    with tempfile.TemporaryDirectory() as td:
        p=Path(td);src=p/'case.kru';out=p/'case.elf'
        for name,code,expected in CASES:
            src.write_text(code)
            binaries=[]
            for cmd in ('build','fast-build'):
                r=subprocess.run([str(KRU),cmd,str(src),str(out)],env=ENV,capture_output=True,timeout=15)
                assert r.returncode==0,(name,cmd,r.stderr)
                exe=subprocess.run([str(out)],env=ENV,capture_output=True,timeout=5)
                assert exe.returncode==expected,(name,cmd,exe.stderr)
                binaries.append(out.read_bytes());checks+=1
            assert binaries[0]==binaries[1], name;checks+=1
        for name,code,msg in BAD:
            src.write_text(code)
            for cmd in ('build','fast-build'):
                r=subprocess.run([str(KRU),cmd,str(src),str(out)],env=ENV,capture_output=True,timeout=15)
                assert r.returncode!=0 and msg in r.stderr,(name,cmd,r.stderr)
                checks+=1
    print('PASS',checks,'frontend/ELF checks')
if __name__=='__main__':main()
