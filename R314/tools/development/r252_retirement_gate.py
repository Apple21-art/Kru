#!/usr/bin/env python3
"""Fail-closed R252 migration audit, not a claim of complete language parity.

Compares observable mature-build behavior against the SSA-wide route. The
release cannot retire the old backend solely because these samples pass.
"""
from pathlib import Path
from importlib.machinery import SourceFileLoader
import subprocess, tempfile, sys
ROOT=Path(__file__).resolve().parents[2]
prior=SourceFileLoader('r251_retirement_gate',str(ROOT/'tools/development/r251_retirement_gate.py')).load_module()
CASES={**prior.CASES,
 'unsigned 32 division':'fn main()->u32 {var x:u32=12345;var y:u32=3;ret x/y;}\n',
 'unsigned 64 division':'fn main()->u64 {var x:u64=12345;var y:u64=3;ret x/y;}\n',
 'unsigned 32 remainder':'fn main()->u32 {var x:u32=12345;var y:u32=7;ret x%y;}\n',
 'unsigned 64 remainder':'fn main()->u64 {var x:u64=12345;var y:u64=7;ret x%y;}\n',
 'unsigned 32 less than':'fn main()->i32 {var x:u32=2147483648;var y:u32=1;if x<y {ret 9;}ret 3;}\n',
 'unsigned 64 less than':'fn main()->i32 {var x:u64=9223372036854775808;var y:u64=1;if x<y {ret 9;}ret 3;}\n',
 'signed right shift':'fn main()->i32 {var x:i32=0-16;var c:i32=2;ret x>>c;}\n',
 'unsigned 64 right shift':'fn main()->u64 {var x:u64=9223372036854775808;var c:u64=63;ret x>>c;}\n',
 'unsigned 32 left shift':'fn main()->u32 {var x:u32=3;var c:u32=4;ret x<<c;}\n',
 'popcnt32':'fn main()->i32 {var x:u32=65535;ret popcnt32(x);}\n',
 'popcnt64':'fn main()->i32 {var x:u64=65535;ret popcnt64(x);}\n',
 'ctz32 zero':'fn main()->i32 {var x:u32=0;var n:i32=ctz32(x);ret n;}\n',
 'ctz64 zero':'fn main()->i32 {var x:u64=0;var n:i32=ctz64(x);ret n;}\n',
 'clz32 zero':'fn main()->i32 {var x:u32=0;var n:i32=clz32(x);ret n;}\n',
 'clz64 zero':'fn main()->i32 {var x:u64=0;var n:i32=clz64(x);ret n;}\n',
 'signed division zero trap':'fn main()->i32 {var a:i32=3;var b:i32=0;ret a/b;}\n',
 'checked shift out of bounds':'fn main()->i32 {var x:i32=1;var c:i32=32;ret x<<c;}\n',
}
def run(*args):
 return subprocess.run([str(x) for x in args],cwd=ROOT,capture_output=True,input=b'',timeout=12)
def main():
 passed=[];blocked=[]
 with tempfile.TemporaryDirectory(prefix='kru-r252-retirement-') as t:
  d=Path(t)
  for i,(name,src) in enumerate(CASES.items()):
   f=d/f'{i}.kru';a=d/f'{i}.old.elf';b=d/f'{i}.wide.elf';f.write_text(src)
   original=run(ROOT/'kru','build',f,a)
   if original.returncode:
    blocked.append((name,'mature compiler rejects sample; audit input must be corrected'));continue
   new=run(ROOT/'kru','ssa-wide-native',f,b)
   if new.returncode or not b.exists():blocked.append((name,'wide path does not lower valid source'));continue
   x=run(a);y=run(b)
   if (x.returncode,x.stdout,x.stderr)!=(y.returncode,y.stdout,y.stderr):
    blocked.append((name,'wide observable result differs'));continue
   passed.append(name)
 for name in passed:print('PASS   ',name)
 for name,reason in blocked:print('BLOCKED',name,'—',reason)
 print(f'R252 retirement smoke audit: {len(passed)} passed, {len(blocked)} blocked out of {len(CASES)} selected cases')
 print('RETIREMENT RED: this suite is deliberately not a substitute for comprehensive wide-path')
 print('ABI, spills, object/FFI, ownership, FP, DWARF, multiversioning, bootstrap and QEMU parity.')
 print('Preserve legacy build and prohibit fallback inside ssa-wide-native.')
 return 1
if __name__=='__main__':sys.exit(main())
