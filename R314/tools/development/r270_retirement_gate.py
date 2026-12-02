#!/usr/bin/env python3
"""R270 retirement gate: new direct pair return != source/ABI parity."""
from pathlib import Path
import subprocess,sys
ROOT=Path(__file__).resolve().parents[2]

def invoke(script):
    return subprocess.run([sys.executable,str(script)],cwd=ROOT,input=b'',
                          capture_output=True,timeout=90)

pair=invoke(ROOT/'tests/r270/test_pair_return_ir32.py')
if pair.returncode!=0:
    print('R270 ERROR: direct IR32 pair ABI tests failed',file=sys.stderr)
    print(pair.stderr.decode(errors='replace')[-700:],file=sys.stderr)
    sys.exit(2)
print(pair.stdout.decode(errors='replace').strip(),flush=True)
old=invoke(ROOT/'tools/development/r269_retirement_gate.py')
stdout=old.stdout.decode(errors='replace')
if old.returncode!=1 or 'R269 BLOCKER: multi-field return accepted by mature, rejected by strict' not in stdout:
    print('R270 ERROR: inherited source-language witness changed or gate malfunctioned',file=sys.stderr)
    print((stdout+old.stderr.decode(errors='replace'))[-1000:],file=sys.stderr)
    sys.exit(2)
print('R270 VERIFIED: direct IR32 supports an internal two-scalar return and capture',flush=True)
print('R270 BLOCKED: multi-field Kru source return still rejected; full source/SSA, SysV FFI ABI, ownership, spilling, DWARF, auto-vectorization, cross-CPU execution and bootstrap parity unproven',flush=True)
sys.exit(1)
