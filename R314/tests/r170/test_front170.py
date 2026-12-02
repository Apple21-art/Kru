#!/usr/bin/env python3
"""Source ABI, deeper grammar, both native compiler paths and bounded failures.
Production compilations run with PATH=/nonexistent (no host assembler/linker).
"""
from pathlib import Path
import os
import random
import subprocess
import tempfile
ROOT=Path(__file__).resolve().parents[2]
KRU=ROOT/'kru'
ENV=dict(os.environ,PATH='/nonexistent')

def run(*args):
    return subprocess.run([str(KRU),*(str(x) for x in args)],env=ENV,
                          capture_output=True,timeout=15)

def test():
    rng=random.Random(0xAA170)
    passed=0
    with tempfile.TemporaryDirectory(prefix='r170-front-') as td:
        td=Path(td);src=td/'src.kru';out=td/'out'
        def compile(source,value,expect_ok=True):
            nonlocal passed
            src.write_text(source)
            outputs=[]
            for cmd in ['fast-build','build']:
                p=run(cmd,src,out)
                if expect_ok:
                    assert p.returncode==0,(cmd,p.stderr[:200],source[:200])
                    assert out.exists()
                    got=subprocess.run([out],env=ENV,timeout=5).returncode
                    assert got==value,(cmd,got,value)
                    outputs.append(out.read_bytes())
                else:
                    assert p.returncode!=0,(cmd,'unexpected success',source[:200])
                    assert b'error' in p.stderr or b'rejected' in p.stderr,p.stderr
                passed+=1
            if expect_ok:assert outputs[0]==outputs[1], 'fused and linked emitted ELFs differ'
        for n in range(1,17):
            p=', '.join(f'x{i}: i32' for i in range(n))
            v=', '.join(str(i+1) for i in range(n))
            f='fn sum('+p+')->i32 { ret '+' + '.join(f'x{i}' for i in range(n))+' }'
            compile(f+'\nfn main()->i32 { ret sum('+v+') }',n*(n+1)//2)
        for n in [8,12,13,14,15,16]:
            p=', '.join(f'x{i}: u64' for i in range(n))
            v=', '.join(str(i+1)+'u64' for i in range(n))
            f='fn sum('+p+')->u64 { ret '+' + '.join(f'x{i}' for i in range(n))+' }'
            compile(f+'\nfn main()->i32 { if sum('+v+') == '+str(n*(n+1)//2)+'u64 { ret 5 } ret 1 }',5)
        # Independent source order exercises descriptor swapping after main.
        p=', '.join(f'a{i}: i32' for i in range(16))
        values=', '.join('1' for _ in range(16))
        compile('fn main()->i32 { ret outer('+values+') }\nfn outer('+p+')->i32 { ret a15+a0+a12 }',3)
        # Grammar nesting: these use independent scopes without bloating vregs.
        for d in [17,33,60,63]:
            compile('fn main()->i32 {'+'{'*d+'let x := 3;'+'}'*d+'ret 7 }',7)
        for d in [33,65,120]:
            compile('fn main()->i32 { ret '+'('*d+'7'+')'*d+' }',7)
        # Overflow cases must be rejected deterministically, no wraparound.
        p=', '.join(f'a{i}: i32' for i in range(17))
        compile('fn f('+p+')->i32 { ret a0 } fn main()->i32 { ret 0 }',0,False)
        compile('fn main()->i32 {'+'{'*65+'ret 1;'+'}'*65+'ret 0 }',0,False)
        compile('fn main()->i32 { ret '+'('*130+'1'+')'*130+' }',0,False)
        # Call arguments get checked against their nominal signatures.
        compile('fn f('+', '.join(f'a{i}:i32' for i in range(16))+')->i32 {ret 0}\n'
                'fn main()->i32 {ret f('+', '.join('1' for _ in range(15))+')}',0,False)
        # Repeat randomized value contracts with 16 independent stack/register args.
        for _ in range(80):
            vv=[rng.randrange(0,8) for i in range(16)]
            code=('fn f('+', '.join(f'a{i}:i32' for i in range(16))+')->i32 {ret '
                  + ' + '.join('a'+str(i) for i in range(16))+'}\nfn main()->i32 { ret f('
                  + ', '.join(str(v) for v in vv)+') }')
            compile(code,sum(vv))
    print('PASS',passed,'native source/ELF checks, 16 arguments, 63 nested scopes, 120 parentheses')
if __name__=='__main__':test()
