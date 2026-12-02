#!/usr/bin/env python3
"""R251 no-fallback retirement gate: smoke progress and remaining parity gaps.

Exits nonzero until the legacy implementation is truly replaceable. The
nine R250 smoke groups are not sufficient to prove language completeness.
"""
from pathlib import Path
import subprocess,tempfile,sys
from importlib.machinery import SourceFileLoader
ROOT=Path(__file__).resolve().parents[2]
mod=SourceFileLoader('r250_retirement_gate',str(ROOT/'tools/development/r250_retirement_gate.py')).load_module()
KRU=ROOT/'kru'
CASES={**mod.CASES,
 'buffer length':'fn main()->i32 {var b:buffer=buf(8);ret buflen(b);}\n',
 'zero-copy view':'fn main()->i32 {var b:buffer=buf(3);set(b,1,29);var v:buffer=subbuf(b,1,1);ret get(v,0);}\n',
 'integer division':'fn main()->i32 {ret 27/3;}\n',
 'getc input':'fn main()->i32 {ret getc();}\n',
 'integer left shift':'fn main()->i32 {ret 1<<3;}\n',
}
def run(*args,stdin=b''):
 return subprocess.run([str(x) for x in args],cwd=ROOT,input=stdin,capture_output=True,timeout=30)
def main():
 passed=[];blocked=[]
 with tempfile.TemporaryDirectory(prefix='kru-r251-retirement-') as tmp:
  d=Path(tmp)
  for i,(name,src) in enumerate(CASES.items()):
   f=d/f'{i}.kru';a=d/f'{i}.old.elf';b=d/f'{i}.new.elf';f.write_text(src)
   old=run(KRU,'build',f,a)
   if old.returncode!=0:raise RuntimeError(f'{name}: reference rejected: {old.stderr!r}')
   old_run=run(a)
   cp=run(KRU,'ssa-wide-native',f,b)
   if cp.returncode!=0 or not b.exists():blocked.append((name,'known-good source not lowered'));continue
   new_run=run(b)
   if (old_run.returncode,old_run.stdout,old_run.stderr)!=(new_run.returncode,new_run.stdout,new_run.stderr):
    blocked.append((name,'observable result differs'))
   else:passed.append(name)
 for name in passed:print('PASS   ',name)
 for name,why in blocked:print('BLOCKED',name,'—',why)
 print(f'R251 feature audit: {len(passed)} passing, {len(blocked)} blocked selected samples (not full-language coverage).')
 # Deletion also requires external ABI, debug, all ownership transfers,
 # generalized regalloc, unusual float semantics, QEMU and bootstrap audits.
 # None has comprehensive *wide sole-backend* verification in this release.
 print('RETIREMENT BLOCKED: aggregate/FFI ABI, full buffer/view API, full ownership and')
 print('reclamation, general spilling, FP corner cases, DWARF, optimizer/cross-CPU')
 print('behavior and native bootstrap require independent wide-path parity audits.')
 print('Keep legacy build available; never silently route ssa-wide-native to it.')
 return 1
if __name__=='__main__':sys.exit(main())
