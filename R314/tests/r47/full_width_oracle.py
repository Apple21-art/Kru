#!/usr/bin/env python3
"""Development-only full-width source differential against independent GCC -O2.

Each native program checks its full 32-bit result against an independent Python
oracle before returning status zero; no process tracing is required. GCC is
used only for reference builds in this test; it is never used by `./kru build`.
"""
import argparse
import json
from pathlib import Path
import random
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parents[2]
MASK=(1<<32)-1

def wrap(x):return x&MASK

def signed(x):
    x=wrap(x)
    return x-(1<<32) if x&(1<<31) else x

def make_loop(x0,n,k,m,b,mode):
    x=wrap(x0); i=0; witness=0; lim=n
    while i<lim:
        if x&1:x=wrap(x+k)
        else:x=wrap(x*m+b)
        if mode=='witness':witness=wrap(witness+x)
        if mode=='bound':lim-=1
        if mode=='counter' and (i&3)==0:i+=1
        i+=1
    if mode=='witness':x=wrap(x+witness)
    sx=signed(x0)
    head=f'pub fn main()->i32{{var x:={sx};var i:=0;'
    if mode=='witness': head+='var witness:=0;'
    if mode=='bound':head+=f'var lim:={n};'
    condition=('lim' if mode=='bound' else str(n))
    source=head+f'while i<{condition}{{if (x & 1) == 1{{x=x+{k};}}else{{x=x*{m}+{b};}}'
    cbody=f'uint32_t x={wrap(x0)}u;uint32_t witness=0u;int i=0;int lim={n};'
    cbody+=f'while(i<{condition}){{if(x&1u)x=x+{wrap(k)}u;else x=x*{wrap(m)}u+{wrap(b)}u;'
    if mode=='witness':source+='witness=witness+x;';cbody+='witness+=x;'
    if mode=='bound':source+='lim=lim-1;';cbody+='lim--;'
    if mode=='counter':source+='if (i & 3) == 0{i=i+1;}';cbody+='if((i&3)==0)i++;'
    source+='i=i+1;}';cbody+='i++;}'
    if mode=='witness':source+='ret x+witness;}';cbody+='return x+witness;'
    else:source+='ret x;}';cbody+='return x;'
    return source,cbody,x

def standalone(cbody,expected):
    # Compare all 32 bits before invoking exit; no ptrace capability required.
    return ('#include <stdint.h>\n'
            '__attribute__((noinline)) static uint32_t compute(void){'+cbody+'}\n'
            '__attribute__((noreturn)) void _start(void){uint32_t r=compute();'
            f' uint32_t status=(r=={expected}u)?0u:100u;'
            ' __asm__ __volatile__("mov $60, %%eax; mov %0, %%edi; syscall"'
            ' : : "r"(status) : "rax","rdi","rcx","r11","memory");'
            ' __builtin_unreachable();}\n')

def checked_run(src,cbody,expected,scratch,seq):
    kp=scratch/'case.kru';ke=scratch/'kru.elf';cp=scratch/'case.c';ce=scratch/'gcc.elf'
    checked=src.replace('pub fn main()', 'fn oracle_result()', 1)
    checked+=f'\npub fn main()->i32{{let actual:=oracle_result();assert_equal(actual,{signed(expected)});ret 0}}\n'
    kp.write_text(checked);cp.write_text(standalone(cbody,expected))
    kr=subprocess.run([str(ROOT/'kru'),'build',str(kp),str(ke)],capture_output=True,timeout=15)
    if kr.returncode:
        raise AssertionError(f'Kru compile case {seq}: {kr.stderr.decode(errors="replace")} source={src}')
    gr=subprocess.run(['gcc','-O2','-fwrapv','-std=c11','-nostdlib','-static','-no-pie',
                       '-fno-stack-protector','-o',str(ce),str(cp)],capture_output=True,timeout=15)
    if gr.returncode:
        raise AssertionError(f'GCC compile case {seq}: {gr.stderr.decode(errors="replace")} C={cbody}')
    for implementation,exe in [('Kru',ke),('GCC',ce)]:
        result=subprocess.run([str(exe)],capture_output=True,timeout=15)
        if result.returncode:
            raise AssertionError((seq,implementation,result.returncode,hex(expected),src,result.stderr))
    return expected

def main():
    p=argparse.ArgumentParser()
    p.add_argument('--random',type=int,default=260)
    p.add_argument('--long',action='store_true',help='include 8,000,001 loop iterations')
    p.add_argument('--json',type=Path)
    a=p.parse_args()
    rng=random.Random(470247)
    cases=[]
    for n in [0,1,2,3,7,8,9,31,32,33,257]:
        for x in [0,1,2,-1,-2,0x7fffffff,-0x80000000]:
            cases.append((x,n,3,5,1,'ordinary'))
    for z in range(a.random):
        n=rng.randrange(0,180)
        x=rng.choice([rng.randint(-0x80000000,0x7fffffff),-0x80000000,0x7fffffff,-1,0,1])
        k=rng.randrange(0,63);m=rng.randrange(0,23);b=rng.randrange(0,63)
        mode=['ordinary','ordinary','witness','bound','counter'][z%5]
        cases.append((x,n,k,m,b,mode))
    if a.long:cases.extend([(1,8000001,3,5,1,'ordinary'),(2,8000001,3,5,1,'ordinary')])
    totals={}
    with tempfile.TemporaryDirectory(prefix='kru-r47-fullwidth-') as t:
        scratch=Path(t)
        for i,(x,n,k,m,b,mode) in enumerate(cases):
            source,cbody,expected=make_loop(x,n,k,m,b,mode)
            checked_run(source,cbody,expected,scratch,i)
            totals[mode]=totals.get(mode,0)+1
            if (i+1)%100==0:
                print(f'full-width Kru/GCC/Python: {i+1}/{len(cases)} PASS',flush=True)
        # Calls: nesting, argument reuse after call, recursion and calls in loops.
        for i in range(100):
            seed=rng.randint(0,0x7fffffff)
            k=rng.randrange(1,17);b=rng.randrange(1,33)
            source=(f'fn inc(x:i32)->i32{{ret x*{k}+{b};}}'
                    'fn mix(x:i32)->i32{var y:=inc(x);ret y+x;}'
                    f'pub fn main()->i32{{var x:={seed};var i:=0;'
                    f'while i<{i%21}{{x=mix(x);i=i+1;}}ret x;}}')
            cbody=f'uint32_t x={seed}u;for(int i=0;i<{i%21};i++)x=x*{k+1}u+{b}u;return x;'
            expected=seed
            for j in range(i%21):expected=wrap(expected*(k+1)+b)
            checked_run(source,cbody,expected,scratch,'call'+str(i))
        totals['call_in_loop_argument_after_call']=100
        for depth in [0,1,2,3,5,7,15,31]:
            source=('fn rec(x:i32)->i32{if x<1{ret 1;}else{ret rec(x-1)+x;}}'
                    f'pub fn main()->i32{{ret rec({depth});}}')
            cbody=f'uint32_t x=1u;for(int i=1;i<={depth};i++)x+=(uint32_t)i;return x;'
            checked_run(source,cbody,1+depth*(depth+1)//2,scratch,'recursive'+str(depth))
        totals['recursion']=8
    print(f'R47 full-width PASS: {sum(totals.values())} programs; breakdown={totals}',flush=True)
    if a.json:a.json.write_text(json.dumps({'count':sum(totals.values()),'breakdown':totals,'seed':470247,'status':'pass','target':'Linux x86-64 full 32-bit assertions'},indent=2)+'\n')

if __name__=='__main__':main()
