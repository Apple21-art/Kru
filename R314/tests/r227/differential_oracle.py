#!/usr/bin/env python3
"""Development-only independent integer oracle for R227 native SSA lowering.
Not used by Kru compilation, generated ELFs, or the public compiler CLI.
"""
import os
import pathlib
import random
import subprocess
import sys
import tempfile

root = pathlib.Path(__file__).resolve().parents[2]
current = pathlib.Path(os.environ.get('KRU_R227_BIN', root/'kru-wide180'))
reference = root/'tests/r227/reference-r226-wide'
rng = random.Random(0x22755A)
ops = ['+', '-', '*', '^', '&', '|']

def signed(x):
    x &= 0xffffffff
    return x if x < 0x80000000 else x - 0x100000000

def build_case(k, forward):
    a, b = rng.randrange(1, 1000), rng.randrange(1, 1000)
    lines = [f'var a:i32={a};', f'var b:i32={b};']
    for _ in range(rng.randrange(8, 26)):
        dst = rng.choice(['a', 'b'])
        sym = rng.choice(ops)
        src = rng.choice(['a', 'b', str(rng.randrange(1, 120))])
        lv = a if dst == 'a' else b
        rv = a if src == 'a' else b if src == 'b' else int(src)
        nv = signed({'+': lambda x,y:x+y, '-':lambda x,y:x-y, '*':lambda x,y:x*y,
                     '^':lambda x,y:x^y, '&':lambda x,y:x&y, '|':lambda x,y:x|y}[sym](lv,rv))
        if dst=='a': a=nv
        else: b=nv
        lines.append(f'{dst}={dst}{sym}{src};')
    result = signed(a+b)
    lines.append('ret a+b;')
    body='\n    '.join(lines)
    if forward:
        src = 'fn compute()->i32 {\n    '+body+'\n}\nfn main()->i32 {ret compute();}\n'
    else:
        src = 'fn main()->i32 {\n    '+body+'\n}\n'
    return src, result & 255

checks=0
smaller=0
with tempfile.TemporaryDirectory(prefix='r227-oracle-') as tmp:
    t=pathlib.Path(tmp)
    for k in range(64):
        source,expected=build_case(k,k%3==0)
        src=t/'case.kru';src.write_text(source)
        for cpu_flag in ('', '--baseline'):
            flag = [cpu_flag] if cpu_flag else []
            old=t/'old.elf';new=t/'new.elf'
            for f in (old,new):
                f.unlink(missing_ok=True)
            for exe,out,opts in ((reference,old,[]), (current,new,['--ssa-lower'])):
                p=subprocess.run([str(exe),str(src),str(out)]+opts+flag,stdout=subprocess.PIPE,stderr=subprocess.PIPE,timeout=20)
                if p.returncode:
                    raise AssertionError(f'{k} {cpu_flag} compile {exe} failed: {p.stderr.decode(errors="replace")}\n{source}')
            results=[]
            for path in (old,new):
                p=subprocess.run([str(path)],capture_output=True,timeout=5)
                results.append((p.returncode,p.stdout,p.stderr))
            if results[0]!=results[1] or results[1][0]!=expected:
                raise AssertionError(f'{k} {cpu_flag}: expected {expected}, reference/new {results}\n{source}')
            if new.stat().st_size < old.stat().st_size:
                smaller+=1
            checks+=4
    print(f'R227 independent integer oracle: {checks} checks passed over 128 reference/current executable pairs; {smaller} R227 outputs smaller')
