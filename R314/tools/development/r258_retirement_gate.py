#!/usr/bin/env python3
"""R258: selected safety checks, never permission to retire the mature compiler."""
from pathlib import Path
import subprocess,sys
ROOT=Path(__file__).resolve().parents[2]
for script in ('tests/r258/test_capacity_profiles.py','tests/r258/test_arithmetic_oracles.py',
               'tests/r257/test_cpu_probe_and_byte_outlining.py'):
    try:
        p=subprocess.run([sys.executable,str(ROOT/script)],cwd=ROOT,input=b'',timeout=240)
    except Exception as err:
        print('R258 retirement blocked by suite execution error:',script,err,file=sys.stderr)
        sys.exit(2)
    if p.returncode:
        print('R258 retirement blocked by failing suite:',script,file=sys.stderr)
        sys.exit(2)
print('R258 RETIREMENT RED: nominal structs, source record limits, aggregate ABI, general')
print('register allocation/spilling, complete ownership/debugger parity, QEMU CPU/OS')
print('generation coverage and self-hosting remain unverified. kru build preserved.')
sys.exit(1)
