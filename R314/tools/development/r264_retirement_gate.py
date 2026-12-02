#!/usr/bin/env python3
"""R264 replacement gate: fail closed until actual, complete parity proof.

This validates the newest strict-backend test and explicitly witnesses one
still-unsupported, valid aggregate feature. It never authorizes legacy deletion.
"""
from pathlib import Path
import subprocess,sys,tempfile
ROOT=Path(__file__).resolve().parents[2]
for name in (
    'tests/r264/test_sparse_relocations.py',
    'tests/r263/test_native_encoding.py',
    'tests/r262/test_ir32_import_preflight.py',
    'tests/r261/test_hash_hardening.py',
    'tests/r260/test_symbol_index.py',
    'tests/r260/test_local_index.py',
    'tests/r259/test_ssa_remap_profiles.py',
    'tests/r258/test_capacity_profiles.py',
):
    try:
        result=subprocess.run([sys.executable,str(ROOT/name)],cwd=ROOT,
                              capture_output=True,input=b'',timeout=180)
    except (OSError,subprocess.TimeoutExpired) as err:
        raise SystemExit(f'R264 retirement gate test infrastructure failed: {name}: {err}')
    if result.returncode:
        sys.stderr.buffer.write(result.stderr[-1500:])
        raise SystemExit(f'R264 retirement gate test failed: {name}')
    print(result.stdout.decode(errors='replace').strip(),flush=True)
with tempfile.TemporaryDirectory(prefix='kru-r264-retirement-') as t:
    d=Path(t)
    source=d/'aggregate.kru'
    source.write_text('struct Point {x:i32,y:i32}\n'
                      'pub fn main()->i32 {let p:=Point{x:3,y:4}; ret p.x+p.y;}\n')
    mature=d/'mature.elf'; strict=d/'strict.elf'
    legacy=subprocess.run([str(ROOT/'kru'),'build',source,mature],
                          cwd=ROOT,capture_output=True,input=b'',timeout=20)
    if legacy.returncode or not mature.exists():
        raise SystemExit(f'R264 retirement gate: baseline aggregate witness failed: {legacy.stderr[-300:]}')
    execution=subprocess.run([str(mature)],capture_output=True,input=b'',timeout=10)
    if execution.returncode!=7:
        raise SystemExit('R264 retirement gate: mature aggregate witness had wrong runtime result')
    wide=subprocess.run([str(ROOT/'kru'),'ssa-wide-native',source,strict],
                        cwd=ROOT,capture_output=True,input=b'',timeout=20)
    if wide.returncode==0:
        raise SystemExit('R264 gate aggregate witness unexpectedly compiled: audit ABI before proceeding')
    if strict.exists():
        raise SystemExit('R264 gate rejected aggregate but published partial executable')
    print('AGGREGATE PARITY BLOCKER: mature compiler returns 7; strict SSA-wide rejects valid nominal Point field accesses.')
print('R264 RETIREMENT BLOCKED: general spilling, full aggregates/FFI ABI, 32-bit source CFG, ownership, DWARF, general SIMD and native bootstrap remain unproven.')
sys.exit(1)
