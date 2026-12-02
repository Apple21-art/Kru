#!/usr/bin/env python3
"""R259 evidence gate. All selected tests can pass without authorizing legacy removal."""
from pathlib import Path
import subprocess,sys
ROOT=Path(__file__).resolve().parents[2]
for script in ('tests/r259/test_ssa_remap_profiles.py',
               'tests/r258/test_capacity_profiles.py',
               'tests/r258/test_arithmetic_oracles.py'):
    try:
        p=subprocess.run([sys.executable,str(ROOT/script)],cwd=ROOT,input=b'',timeout=240)
    except Exception as err:
        print('R259 retirement gate: suite execution failed:',script,err,file=sys.stderr)
        sys.exit(2)
    if p.returncode:
        print('R259 retirement gate: suite failed:',script,file=sys.stderr)
        sys.exit(2)
print('R259 RETIREMENT BLOCKED: selected capacity/safety cases pass but complete')
print('HIR/SSA aggregate/FFI ABI, ownership, spilling, DWARF/unwind, universal')
print('CPU compatibility and native bootstrap parity remain unproven. kru build preserved.')
sys.exit(1)
