#!/usr/bin/env python3
"""Cross-check source optimizer, independent Machine interpreter and emitted ELF.

Every sample runs source->typed Machine, Machine->ELF, and both production build
paths; this is separate from custom Machine-wire stress fixtures.
"""
import json
import os
from pathlib import Path
import random
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / 'tools/development'))
from verify_machine176 import Program

KRU = ROOT/'kru'
ENV = {**os.environ,'PATH':'/nonexistent'}
RNG = random.Random(0x176C0DE)


def command(*args):
    return subprocess.run([str(x) for x in args],capture_output=True,env=ENV,timeout=15)


def main():
    cases=[]
    cases += [
        ('if_true','fn main()->i32 {if 3<4 {ret 17;}ret 7;}',17),
        ('if_false','fn main()->i32 {if 3>4 {ret 17;}ret 7;}',7),
        ('loop','fn main()->i32 {var s:=0;for i in 0..20 {s+=i;}ret s;}',190),
        ('skip','fn main()->i32 {var s:=0;for i in 0..20 {if i==7 {continue;}s+=i;}ret s;}',183),
        ('join','fn sum(x:i32)->i32 {var n:=x;if x<5 {n+=7;}else {n+=9;}ret n;} fn main()->i32 {ret sum(4);}',11),
        ('mixed','fn calc(x:i32,y:i32)->i32 {ret x*y+3;}fn main()->i32 {ret calc(7,9);}',66),
        ('wide_const','fn main()->i32 {let a:i64=31i64;let b:i64=19i64;ret cast<i32>(a+b);}',50),
        ('tall_args','fn f(a:i32,b:i32,c:i32,d:i32,e:i32,f:i32,g:i32,h:i32,i:i32,j:i32,k:i32,l:i32,m:i32,n:i32,o:i32,p:i32)->i32 {ret a+b+c+d+e+f+g+h+i+j+k+l+m+n+o+p;}fn main()->i32 {ret f(1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16);}',136),
    ]
    for i in range(80):
        n=RNG.randrange(0,35)
        a=RNG.randrange(-30,90)
        b=RNG.randrange(0,8)
        code=(f'fn main()->i32 {{var x: i32 = {a};var j:=0;'
              f'while j<{n} {{x+= {b};j+=1;}} ret x & 255;}}')
        cases.append((f'loop_random_{i}',code,(a+b*n)&255))
    outcomes={'source_cases':0,'comparisons':0,'max_peak_live':0,'formats':{}}
    with tempfile.TemporaryDirectory(prefix='r176-source-') as td:
        p=Path(td)
        source,machine,native,full,fast=[p/x for x in
                                        ('sample.kru','machine.bin','machine.elf','full.elf','fast.elf')]
        for name,code,want in cases:
            source.write_text(code)
            v=command(KRU,'typed-machine',source,machine)
            assert v.returncode==0,(name,'typed-machine',v.stderr)
            program=Program(machine.read_bytes())
            predicted=program.evaluate()
            assert predicted==want,(name,'interpreter',predicted,want)
            v=command(KRU,'machine-build',machine,native)
            assert v.returncode==0,(name,'machine-build',v.stderr)
            for dest,action in ((full,'build'),(fast,'fast-build')):
                v=command(KRU,action,source,dest)
                assert v.returncode==0,(name,action,v.stderr)
            assert native.read_bytes()==full.read_bytes()==fast.read_bytes(), (name,'ELF identity')
            native.chmod(0o700)
            v=command(native)
            assert v.returncode==predicted,(name,'execution',v.returncode,predicted,v.stderr)
            outcomes['source_cases']+=1
            outcomes['comparisons']+=4
            outcomes['max_peak_live']=max(outcomes['max_peak_live'],program.describe()['peak_live'])
            fmt=program.magic
            outcomes['formats'][fmt]=outcomes['formats'].get(fmt,0)+1
    print(json.dumps(outcomes,indent=2,sort_keys=True))
    return outcomes


if __name__=='__main__':main()
