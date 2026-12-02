#!/usr/bin/env python3
"""R58 first-class native signed i64 integration and differential regression.

Python is a developer-only testing oracle, not part of Kru's normal build.
If KRU_R58_DEV is set, use the three unpackaged development ELFs; otherwise
exercise normal `kru build` reconstructed from pinned R0/R2 native images.
"""
import os
import pathlib
import random
import subprocess
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[2]
DEV = os.environ.get('KRU_R58_DEV')
RNG = random.Random(580058)
MIN = -(1<<63)
MAX = (1<<63)-1
count = {'valid':0, 'traps':0, 'invalid':0}

def sign(v):
    v &= (1<<64)-1
    return v if v < (1<<63) else v-(1<<64)

def check(directory, code, expect=42, invalid=False, panic=False):
    source = directory/'case.kru'
    source.write_text(code)
    exe = directory/'case.elf'
    exe.unlink(missing_ok=True)
    if DEV:
        p = pathlib.Path(DEV)
        data = code.encode()
        for stage in ('source37','ssa37','ssa37','machine37'):
            got = subprocess.run([str(p/(stage+'.elf'))], input=data, capture_output=True, timeout=8)
            if got.returncode: break
            data = got.stdout
        if not got.returncode:
            exe.write_bytes(data)
            exe.chmod(0o755)
    else:
        got = subprocess.run([str(ROOT/'kru'),'build',str(source),str(exe)],capture_output=True,timeout=30)
    if invalid:
        assert got.returncode != 0 and not exe.exists(), (code, got.stderr.decode(errors='replace'))
        count['invalid']+=1
        return
    assert got.returncode == 0 and exe.exists(), (code, got.stderr.decode(errors='replace'))
    ran = subprocess.run([str(exe)],capture_output=True,timeout=8)
    if panic:
        assert ran.returncode == 101 and b'invalid integer operation' in ran.stderr, (code, ran.returncode, ran.stderr)
        count['traps']+=1
    else:
        assert ran.returncode == expect, (code, ran.returncode, expect, ran.stderr)
        count['valid']+=1

with tempfile.TemporaryDirectory(prefix='kru-r58-') as td:
    t=pathlib.Path(td)
    checks=[
      ('9223372036854775807',MAX), ('-9223372036854775808',MIN),
      ('0x7fff_ffff_ffff_ffff',MAX), ('-0x8000000000000000',MIN),
      ('0b1_00000000000000000000000000000000',1<<32),
      ('0o777777777777777777777', (1<<63)-1),
      ('2147483648',1<<31), ('-2147483649',-2147483649),
      ('0',0), ('-1',-1), ('0xffffffff',0xffffffff),
    ]
    for literal,expected in checks:
        check(t, f'pub fn main()->i64{{ let n:i64:={literal}\n if n=={expected} {{ret 42}} else {{ret 2}} }}')
    for value in ('9223372036854775808','-9223372036854775809','0xffffffffffffffff',
                  '0x1_0000_0000_0000_0000', '999999999999999999999999999999999999999999'):
        check(t, f'pub fn main()->i64{{ ret {value} }}',invalid=True)
    for value in ('-9223372036854775809','2147483648'):
        check(t, f'pub fn main()->i32{{ ret {value} }}',invalid=True)
    ops = {
      '+=': lambda a,b: sign(a+b), '-=':lambda a,b:sign(a-b),
      '*=':lambda a,b:sign(a*b),
      '&=':lambda a,b:sign(a&b), '^=':lambda a,b:sign(a^b), '|=':lambda a,b:sign(a|b),
      '<<=':lambda a,b:sign(a<<b), '>>=':lambda a,b:sign(a>>b),
      '/=':lambda a,b:sign((abs(a)//abs(b))*(-1 if (a<0)^(b<0) else 1)),
      '%=':lambda a,b:sign(a-((abs(a)//abs(b))*(-1 if (a<0)^(b<0) else 1))*b),
    }
    for op,fn in ops.items():
        for i in range(18):
            a=RNG.randrange(MIN,MAX+1)
            b=RNG.randrange(0,64) if op in ('<<=','>>=') else RNG.randrange(MIN,MAX+1)
            if op in ('/=','%=') and b==0: b=1
            if i==0:a,b=MIN,1
            if i==1:a,b=MAX,1
            if i==2:a,b=-17,3
            outcome=fn(a,b)
            check(t,f'''pub fn main()->i64{{
  var x:i64:={a}
  let other:i64:={b}
  x {op} other
  if x=={outcome}{{ret 42}} else{{ret 8}}
}}''')
    for val in (MIN,-9000000000000,-1,0,1,1<<33,MAX):
        for other in (MIN,-1,0,1,MAX):
            expected=val<other
            check(t, f'pub fn main()->i64{{ if {val} < {other} {{ret {42 if expected else 1}}} else {{ret {1 if expected else 42}}} }}')
    for op,b in [('<<=',64),('>>=',-1),('/=',0),('%=',0)]:
        check(t,f'pub fn main()->i64{{var x:i64:=3\nx {op} {b}\nret x}}',panic=True)
    for op in ('/=', '%='):
        check(t,f'pub fn main()->i64{{var x:i64:={MIN}\nx {op} -1\nret x}}',panic=True)
    check(t,'''fn twice(a:i64)->i64 {ret a * 2}
fn sum(a:i64,b:i64)->i64 {ret a+b}
pub fn main()->i64{
 var x:i64:=2000000000
 loop {
   x += 1000000000
   if x < 5000000000 {continue}
   else {break}
 }
 if sum(twice(x),-5000000000)==5000000000 {ret 42}
 ret 1
}''')
    for s in (
      'fn foo(x:i32)->i64{ret x} pub fn main()->i64{ret foo(1)}',
      'pub fn main()->i64{let x:i32:=2\nret x}',
      'fn foo(x:i64)->i64{ret x} pub fn main()->i32{ret foo(1)}',
      'pub fn main()->i64{ret 1.5}',
    ):
        check(t,s,invalid=True)
    check(t,'pub fn main()->i32{ret 42}')
print('R58 PASS:',count)
