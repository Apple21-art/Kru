#!/usr/bin/env python3
"""R266 strict replacement gate. Never authorizes removal while broad parity is open."""
from pathlib import Path
import subprocess,sys,tempfile
ROOT=Path(__file__).resolve().parents[2]

def compile_(mode,src,elf):
 elf.unlink(missing_ok=True)
 r=subprocess.run([str(ROOT/'kru'),mode,str(src),str(elf)],cwd=ROOT,capture_output=True,input=b'',timeout=30)
 if (r.returncode==0)!=elf.exists():
  raise SystemExit(f'R266 gate: {mode} partial/missing executable, rc={r.returncode}, stderr={r.stderr[-300:]!r}')
 return r

with tempfile.TemporaryDirectory(prefix='kru-r266-gate-') as td:
 d=Path(td);src=d/'source.kru';old=d/'old.elf';new=d/'new.elf'
 witnesses={
  'local': 'struct Point{x:i32,y:i32}\nfn main()->i32{let p:=Point{x:3,y:4};ret p.x+p.y;}',
  'by-value internal': 'struct Point{x:i32,y:i32}\nfn sum(p:Point)->i32{ret p.x+p.y;}\nfn main()->i32{let p:=Point{x:3,y:4};ret sum(p);}',
  'by-value return': 'struct Point{x:i32,y:i32}\nfn make()->Point{let p:=Point{x:3,y:4};ret p;}\nfn main()->i32{let p:=make();ret p.x+p.y;}',
 }
 for name,source in witnesses.items():
  src.write_text(source+'\n')
  a=compile_('build',src,old)
  if a.returncode:raise SystemExit(f'R266 gate mature rejected valid {name}: {a.stderr[-300:]!r}')
  result=subprocess.run([str(old)],capture_output=True,input=b'',timeout=10)
  if result.returncode!=7:raise SystemExit(f'R266 gate mature runtime failed for {name}')
  b=compile_('ssa-wide-native',src,new)
  if name=='by-value return':
   if b.returncode==0: raise SystemExit('R266 gate: struct return unexpectedly supported; audit complete ABI/return lowering')
   print('R266 BLOCKER: mature aggregate-return witness works, strict backend rejects',flush=True)
  else:
   if b.returncode: raise SystemExit(f'R266 gate strict rejected {name}: {b.stderr[-300:]!r}')
   result=subprocess.run([str(new)],capture_output=True,input=b'',timeout=10)
   if result.returncode!=7:raise SystemExit(f'R266 gate strict result incorrect for {name}')
   print(f'R266 PARITY SAMPLE: {name} returns 7 in mature and strict',flush=True)
print('R266 RETIREMENT BLOCKED: aggregate returns / FFI layout, wider source/CFG records, register spilling, full ownership/unwinding, DWARF, vectorizer, QEMU and self-hosting unproven.',flush=True)
sys.exit(1)
