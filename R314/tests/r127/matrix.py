#!/usr/bin/env python3
"""Dev-only SysV aggregate stack/register-hole oracle, first-party native code path."""
from pathlib import Path
import itertools
import os
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parents[2]
KRU=ROOT/'kru'
SAMPLES={'i32':'-2147483647','u32':'4294967295u32',
         'i64':'-9223372036854775807i64','u64':'18446744073709551615u64'}

def make(a,b,kind,stack2):
    va,vb=SAMPLES[a],SAMPLES[b]
    # A full INTEGER/INTEGER aggregate is needed to force the first spill.
    # Any of the four scalar types occupies an independently typed ABI slot.
    other='struct Q {x:u64,y:i64}\n' if stack2 else ''
    pass_q=',q:Q' if stack2 else ''
    send_q=',q' if stack2 else ''
    construct_q='let q:=Q{x:9223372036854775808u64,y:-41i64}\n' if stack2 else ''
    if kind=='packed':
        tail='struct Tail {x:i32,y:u32}'
        value='let t:=Tail{x:-33,y:4294967295u32}'
        types='i32','u32'
        v1,v2='-33','4294967295u32'
    else:
        tail='struct Tail {x:u64}'
        value='let t:=Tail{x:9223372036854775808u64}'
        types='u64',None
        v1,v2='9223372036854775808u64',None
    arg='1i64,2i64,3i64,4i64,5i64,p'+send_q+',t'
    typ1,typ2=types
    fn2=f'fn second(a:i64,b:i64,c:i64,d:i64,e:i64,p:P{pass_q},t:Tail)->{typ2}{{ret t.y}}' if typ2 else ''
    assert2=f'assert_equal(second({arg}),{v2})' if typ2 else ''
    return f'''struct P{{x:{a},y:{b}}}
{other}{tail}
fn left(a:i64,b:i64,c:i64,d:i64,e:i64,p:P{pass_q},t:Tail)->{a}{{ret p.x}}
fn right(a:i64,b:i64,c:i64,d:i64,e:i64,p:P{pass_q},t:Tail)->{b}{{ret p.y}}
fn first(a:i64,b:i64,c:i64,d:i64,e:i64,p:P{pass_q},t:Tail)->{typ1}{{ret t.x}}
{fn2}
pub fn main()->i32{{
 let p:=P{{x:{va},y:{vb}}}
 {construct_q}
 {value}
 assert_equal(left({arg}),{va})
 assert_equal(right({arg}),{vb})
 assert_equal(first({arg}),{v1})
 {assert2}
 ret 0
}}
'''

def main():
    # Packed p(32,32) does not spill. Use only cases with at least one 64-bit field.
    # When one field is 32-bit, the pair still consumes two eightbytes by alignment.
    cases=[(a,b,k,s) for a,b,k,s in itertools.product(SAMPLES,SAMPLES,('single','packed'),(False,True))
           if not (a in ('i32','u32') and b in ('i32','u32'))]
    with tempfile.TemporaryDirectory(prefix='kru-r127-') as d:
        d=Path(d)
        for ix,(a,b,kind,extra) in enumerate(cases):
            src=d/f'case{ix}.kru';exe=d/f'case{ix}.elf'
            src.write_text(make(a,b,kind,extra))
            c=subprocess.run([str(KRU),'fast-build',str(src),str(exe)],
                             env={'PATH':'/nonexistent'},capture_output=True,timeout=12)
            if c.returncode: raise AssertionError((ix,a,b,kind,extra,'compile',c.stderr.decode(),src.read_text()))
            r=subprocess.run([str(exe)],capture_output=True,timeout=12)
            if (r.returncode,r.stdout,r.stderr)!=(0,b'',b''):
                raise AssertionError((ix,a,b,kind,extra,'run',r.returncode,r.stderr))
    print(f'R127 ABI randomized matrix PASS: {len(cases)}/{len(cases)} complete byte-width, nominal and stack-placement cases')

if __name__=='__main__':main()
