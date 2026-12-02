#!/usr/bin/env python3
"""Conservative source-SSA retirement gate; returning 1 is intentional."""
from pathlib import Path
import subprocess,tempfile,sys
ROOT=Path(__file__).resolve().parents[2]

def run(*args):
    return subprocess.run([str(a) for a in args],cwd=ROOT,input=b'',capture_output=True,timeout=60)

for f in ['tests/r272/test_pair_adapter_contract.py','tests/r271/test_pair_source.py']:
    p=run(sys.executable,ROOT/f)
    if p.returncode:
        raise SystemExit(f'R273 ERROR: {f}: '+p.stderr.decode(errors='replace')[-800:])
    print(p.stdout.decode(errors='replace').strip(),flush=True)

with tempfile.TemporaryDirectory(prefix='kru-r273-gate-') as d:
    d=Path(d)
    src=d/'multi.kru';out=d/'multi.elf'
    src.write_text('struct P{x:i32,y:i32}\nfn f()->P{ret P{x:3,y:4};}\nfn main()->i32{let p:=f();ret p.x+p.y;}\n')
    p=run(ROOT/'kru','wide-native',src,out)
    if p.returncode or not out.is_file(): raise SystemExit('R273 ERROR: two-field direct source return rejected')
    if run(out).returncode!=7: raise SystemExit('R273 ERROR: two-field direct source result incorrect')
    out.unlink()
    p=run(ROOT/'kru','ssa-wide-native',src,out)
    if p.returncode==0 or out.exists():
        raise SystemExit('R273 ERROR: multi-result source SSA was accepted without a validated parity update')
    src.write_text('struct P{x:i32,y:i32,z:i32}\nfn f()->P{ret P{x:1,y:2,z:3};}\nfn main()->i32{ret 0;}\n')
    p=run(ROOT/'kru','wide-native',src,out)
    if p.returncode==0 or out.exists():
        raise SystemExit('R273 ERROR: unsupported three-field return was accepted')
print('R273 VERIFIED: source-origin two-field return and robust adapter, no fallback')
print('R273 BLOCKED: multi-value HIR/SSA, 3+ returns, SysV/FFI ABI, source/CFG 32-bit indices, spilling, ownership-unwind, DWARF, vectorizer, cross-generation/QEMU, and self-hosting')
sys.exit(1)
