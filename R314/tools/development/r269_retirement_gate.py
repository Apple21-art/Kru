#!/usr/bin/env python3
"""Strict retire gate: witnesses narrow return capability while refusing to
retire mature compiler until multi-field returns and broader parity pass.
The exit code is ALWAYS 1 until a separately reviewed full gate exists.
"""
from pathlib import Path
import subprocess,tempfile,sys
ROOT=Path(__file__).resolve().parents[2]
KRU=ROOT/'kru'

def compile_(mode,src,elf):
    elf.unlink(missing_ok=True)
    r=subprocess.run([str(KRU),mode,str(src),str(elf)],cwd=ROOT,
                     input=b'',capture_output=True,timeout=30)
    if r.returncode<0 or (r.returncode==0)!=elf.is_file():
        raise SystemExit(f'R269 gate: compiler crashed or published partial output {mode}: {r.returncode}, {r.stderr[-200:]!r}')
    return r

def execute(elf):
    r=subprocess.run([str(elf)],capture_output=True,input=b'',timeout=10)
    if r.returncode<0 or r.returncode!=7:
        raise SystemExit(f'R269 gate: runtime mismatch {elf.name}: {r.returncode}, {r.stderr[-200:]!r}')

with tempfile.TemporaryDirectory(prefix='kru-r269-retirement-') as tmp:
    d=Path(tmp);src=d/'source.kru';old=d/'old.elf';new=d/'new.elf'
    witnesses={
      'local flat nominal':'struct Point{x:i32,y:i32}\nfn main()->i32{let p:=Point{x:3,y:4};ret p.x+p.y;}',
      'flat nominal params':'struct Point{x:i32,y:i32}\nfn sum(p:Point)->i32{ret p.x+p.y;}\nfn main()->i32{let p:=Point{x:3,y:4};ret sum(p);}',
      'one-field nominal return':'struct Point{x:i32}\nfn mk()->Point{let p:=Point{x:7};ret p;}\nfn main()->i32{let p:=mk();ret p.x;}',
      'nested nominal call':'struct Point{x:i32}\nfn mk(n:i32)->Point{ret Point{x:n+4};}\nfn take(p:Point)->i32{ret p.x;}\nfn main()->i32{ret take(mk(3));}',
      'nominal call field':'struct Point{x:i32}\nfn mk(n:i32)->Point{let p:=Point{x:n+4};ret p;}\nfn main()->i32{ret mk(3).x;}',
      'direct nominal return':'struct Point{x:i32}\nfn mk()->Point{ret Point{x:7};}\nfn main()->i32{let p:=mk();ret p.x;}',
      'multi-field nominal return':'struct Point{x:i32,y:i32}\nfn mk()->Point{let p:=Point{x:3,y:4};ret p;}\nfn main()->i32{let p:=mk();ret p.x+p.y;}',
    }
    for title,source in witnesses.items():
        src.write_text(source+'\n')
        a=compile_('build',src,old)
        if a.returncode:raise SystemExit(f'R269 gate: mature rejected {title}: {a.stderr[-200:]!r}')
        execute(old)
        b=compile_('ssa-wide-native',src,new)
        if title=='multi-field nominal return':
            if b.returncode==0:raise SystemExit('R269 gate: multi-field return changed; audit before retiring legacy')
            print('R269 BLOCKER: multi-field return accepted by mature, rejected by strict',flush=True)
        else:
            if b.returncode:raise SystemExit(f'R269 gate: strict rejected {title}: {b.stderr[-200:]!r}')
            execute(new)
            print(f'R269 SAMPLE PARITY: {title} => 7',flush=True)
# R269 independently verified language extension: mature mode itself rejects
# inline constructors at call sites, so do NOT call this a parity pass.
with tempfile.TemporaryDirectory(prefix='kru-r269-literal-') as tmp:
    d=Path(tmp); src=d/'direct.kru'; out=d/'strict.elf'; mature=d/'mature.elf'
    src.write_text('struct Point{x:i32,y:i32}\nfn sum(p:Point)->i32{ret p.x+p.y;}\nfn main()->i32{ret sum(Point{y:4,x:3});}\n')
    r=compile_('ssa-wide-native',src,out)
    if r.returncode: raise SystemExit(f'R269 gate: strict inline literal unexpectedly rejected: {r.stderr[-200:]!r}')
    execute(out)
    print('R269 EXTENSION: typed inline constructor argument => 7',flush=True)
    r=compile_('build',src,mature)
    if r.returncode==0: print('R269 NOTE: mature also accepts inline literal on this build; audit parity',flush=True)
    else: print('R269 NOTE: mature rejects inline literal; test is an independent oracle, not parity',flush=True)
print('R269 RETIREMENT BLOCKED: multi-field return/FFI aggregate ABI, wide source CFG, general spills, ownership, DWARF, vectorizer, cross-CPU QEMU, self-hosting unverified.',flush=True)
sys.exit(1)
