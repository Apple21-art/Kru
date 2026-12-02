#!/usr/bin/env python3
"""R236-compatible allocator oracle: output parity, not a false R219 byte match.

The historical R220 test imposes byte-identical ELF codegen to R219 except
page probes. R235 already differs in debug mode for seed 22; therefore this
release compares R236 *exactly* with the pinned R235 compiler and checks
observable behavior against the shipped R219 reference.
"""
from pathlib import Path
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parents[1]
NEW=ROOT/'kru-wide180'
PREVIOUS=ROOT/'tests/r236/r235-reference'
R219=ROOT/'tests/r220/r219-reference'


def source(seed):
    parts=['fn pad(n:i32)->i32 {var x:i32=n;']
    parts.extend('x=x+1;' for _ in range(seed*9+1))
    parts.extend(('ret x;}','fn work(n:i32)->i32 {var s:i32=n;'))
    for k in range(116+seed%31):
        parts.append(f'var v{k}:i32=s+n+{(k*17+seed)%127+1};')
        for j in range(7+seed%4):
            a=(k*5+seed*19+j)%31+1
            if (k+j+seed)%3==0:
                parts.append(f'v{k}=v{k}^(n+{a});')
            else:
                parts.append(f'v{k}=v{k}+(n&{a})+{j};')
        parts.append(f'if (v{k}&1)==0 {{s=s^v{k};}} else {{s=s+v{k};}}'
                     if k%2==0 else f's=s+v{k};')
    parts.append('ret s;}')
    parts.append(f'fn main()->i32 {{ret work(pad({seed+1}));}}')
    return '\n'.join(parts)+'\n'


def compile_(compiler,src,dst,flags):
    p=subprocess.run([str(compiler),str(src),str(dst),*flags],capture_output=True,timeout=40)
    assert p.returncode==0,(compiler,src,flags,p.stderr,p.stdout)


def run(path):
    p=subprocess.run([str(path)],capture_output=True,timeout=10)
    return p.returncode,p.stdout,p.stderr


def main():
    checks=0
    with tempfile.TemporaryDirectory(prefix='kru-r236-allocator-') as td:
        t=Path(td)
        for seed in (0,7,14,22):
            src=t/'case.kru'
            src.write_text(source(seed))
            for flags in ((),('--debug',),('--baseline',),('--debug','--baseline')):
                current=t/'current.elf'; prior=t/'prior.elf'; original=t/'original.elf'
                for path in (current,prior,original):
                    path.unlink(missing_ok=True)
                compile_(NEW,src,current,flags)
                compile_(PREVIOUS,src,prior,flags)
                compile_(R219,src,original,flags)
                assert current.read_bytes()==prior.read_bytes(),(seed,flags,'R235 regression')
                assert run(current)==run(prior)==run(original),(seed,flags,'runtime mismatch')
                checks+=1
    print(f'R236 allocator compatibility: {checks} R235 exact-ELF pairs and {checks} R219 runtime parity pairs passed')
    print('Historical R220 requirement of R219 byte-identical output is NOT claimed.')

if __name__=='__main__':main()
