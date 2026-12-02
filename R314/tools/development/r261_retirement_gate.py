#!/usr/bin/env python3
"""Evidence gate deliberately cannot authorize R261 legacy backend deletion.
All selected smoke checks can pass while unsupported source/ABI behavior remains.
"""
from pathlib import Path
import subprocess,sys
ROOT=Path(__file__).resolve().parents[2]
for test in ('tests/r261/test_hash_hardening.py',
             'tests/r260/test_symbol_index.py','tests/r260/test_local_index.py',
             'tests/r259/test_ssa_remap_profiles.py',
             'tests/r258/test_capacity_profiles.py',
             'tests/r258/test_arithmetic_oracles.py'):
    try:
        result=subprocess.run([sys.executable,ROOT/test],cwd=ROOT,
                              capture_output=True,input=b'',timeout=180)
    except Exception as error:
        print('R261 gate: test execution error',test,error,file=sys.stderr)
        sys.exit(2)
    if result.returncode:
        print('R261 gate: failed',test,result.stderr[-500:],file=sys.stderr)
        sys.exit(2)
    print(result.stdout.decode(errors='replace').strip())
print('R261 RETIREMENT BLOCKED: selected source, scope, capacity, SSA and')
print('arithmetic checks pass, but nominal aggregates, full SSA/HIR, general')
print('spilling, complete FFI ABI, ownership/unwinding, DWARF, automatic')
print('vectorization, cross-generation emulation and native bootstrap parity')
print('are not proven. kru build and the legacy path remain intact.')
sys.exit(1)
