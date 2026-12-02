#!/usr/bin/env python3
"""R47 compile-time idiom guard audit (development-only).

Compare the current backend with the same ledger built with only the periodic fold disabled.
The smaller object on admitted cases proves the guarded lowering executed,
not merely that the unoptimized fallback happened to return the right value.
The independent full-width oracle is tests/r47/full_width_oracle.py.
"""
from pathlib import Path
import hashlib, subprocess, tempfile, json
R=Path(__file__).resolve().parents[2]
BASE=R/'tests/r46/r45_machine37.elf.hex'
EXPECTED='b252a7f214e3dee5d3eb8bb3d659c63786a16cbcdd4f572909ebe4df0b43b398'

def run(argv, data=None):
    p=subprocess.run([str(x) for x in argv],input=data,capture_output=True,timeout=30)
    if p.returncode:raise AssertionError(f'{argv}: rc={p.returncode} err={p.stderr[:250]!r}')
    return p.stdout

def source(n,x=1,k=3,m=5,b=1,extra=''):
    before='var witness:=0;' if extra=='witness' else ''
    body=('witness=witness+x;' if extra=='witness' else '')
    tail='x+witness' if extra=='witness' else 'x'
    return (f'pub fn main()->i32{{var x:={x};var i:=0;{before}while i<{n}{{'
            f'if (x & 1) == 1{{x=x+{k};}}else{{x=x*{m}+{b};}}{body}i=i+1;}}ret {tail};}}\n')

with tempfile.TemporaryDirectory(prefix='kru-r47-guards-') as t:
    t=Path(t);old=t/'old-machine.elf'
    # Comparing complete R45/R60 output sizes confounds this pass with newer
    # register banks and frame elimination. Hold those optimizations constant.
    ledger=(R/'compiler/machine/machine37.S').read_text()
    needle=' call try_periodic_pair'
    assert ledger.count(needle)==1
    (t/'control.S').write_text(ledger.replace(needle,' xor eax,eax /* disabled periodic-fold control */'))
    run(['as','--64','-o',t/'machine37_r40.o',t/'control.S'])
    run(['ld','-pie','--no-dynamic-linker','--build-id=none','--hash-style=gnu','-o',old,t/'machine37_r40.o'])
    old.chmod(0o700)
    accept=[];decline=[]
    fixtures=[
       ('odd3',source(3),True),
       ('odd9',source(9),True),
       ('odd257',source(257,x=-1,k=3,m=5,b=1),True),
       ('odd8m1',source(8_000_001),True),
       ('even8m',source(8_000_000),True),
       ('zero',source(0),False),
       ('one',source(1),False),
       ('wrong_parity',source(9,x=2),False),
       ('wrong_k',source(9,k=4),False),
       ('wrong_m',source(9,m=6),False),
       ('wrong_b',source(9,b=2),False),
       ('intermediate_observed',source(9,extra='witness'),False),
    ]
    for name,src,should in fixtures:
        sourcefile=t/'case.kru';machine=t/'case.kmach';sourcefile.write_text(src)
        run([R/'kru','source-machine',sourcefile,machine])
        raw=machine.read_bytes()
        previous=run([old],raw)
        improved=run([R/'build/bootstrap/kru-machine37.elf'],raw)
        if should:
            if not len(improved)<len(previous)-25:
                raise AssertionError(f'expected optimized {name}, sizes {len(previous)} -> {len(improved)}')
            accept.append({'name':name,'previous_bytes':len(previous),'now_bytes':len(improved)})
        else:
            if len(improved)<len(previous)-25:
                raise AssertionError(f'guard accepted unsafe/noneligible {name}, sizes {len(previous)} -> {len(improved)}')
            decline.append({'name':name,'previous_bytes':len(previous),'now_bytes':len(improved)})
    print(f'R47 guard paths verified: {len(accept)} admitted, {len(decline)} declined')
    (R/'evidence/r47').mkdir(parents=True,exist_ok=True)
    (R/'evidence/r47/guards.json').write_text(json.dumps({'accepted':accept,'declined':decline},indent=2)+'\n')
