#!/usr/bin/env python3
"""R271: preserve genuine missing SSA & ABI retirement blockers."""
from pathlib import Path
import subprocess,sys,tempfile
ROOT=Path(__file__).resolve().parents[2]

def run(args,**kw):
    return subprocess.run([str(x) for x in args],cwd=ROOT,input=b'',
                          capture_output=True,timeout=30,**kw)

checks=run([sys.executable,ROOT/'tests/r271/test_pair_source.py'])
if checks.returncode:
    print('R271 ERROR: source aggregate tests failed',checks.stderr.decode(errors='replace')[-900:],file=sys.stderr)
    sys.exit(2)
print(checks.stdout.decode(errors='replace').strip(),flush=True)
with tempfile.TemporaryDirectory(prefix='kru-r271-gate-') as work:
    d=Path(work)
    src=d/'witness.kru'
    src.write_text('struct P{x:i32,y:i32}\nfn make()->P{ret P{y:4,x:3};}\nfn main()->i32{let p:=make();ret p.x+p.y;}\n')
    elf=d/'out.elf'
    wide=run([ROOT/'kru','wide-native',src,elf])
    if wide.returncode or not elf.is_file():sys.exit('R271 ERROR: native pair-source contract failed')
    execute=run([elf])
    if execute.returncode!=7:sys.exit('R271 ERROR: native pair-source result differs')
    elf.unlink()
    strict=run([ROOT/'kru','ssa-wide-native',src,elf])
    if strict.returncode==0 or elf.exists():sys.exit('R271 ERROR: SSA barrier changed; audit before retirement')
    three=d/'three.kru'
    three.write_text('struct P{x:i32,y:i32,z:i32}\nfn f()->P{ret P{x:1,y:2,z:3};}\nfn main()->i32{ret 0;}\n')
    over=run([ROOT/'kru','wide-native',three,elf])
    if over.returncode==0 or elf.exists():sys.exit('R271 ERROR: unimplemented 3-field ABI incorrectly accepted')
print('R271 VERIFIED: 2-field source returns are native, independently verified in wide-native',flush=True)
print('R271 BLOCKED: multi-result source SSA, 3+ value returns, full SysV/FFI ABI, 32-bit source CFG, spilling, ownership, DWARF, auto-vectorization, QEMU generations and bootstrap parity remain incomplete',flush=True)
sys.exit(1)
