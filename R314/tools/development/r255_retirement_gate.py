#!/usr/bin/env python3
"""R255 refusal-to-retire gate. CPU dispatch passes do not imply language parity.

This gate deliberately remains red until complete strict-source HIR/SSA,
register spilling, aggregate ABI, ownership, FP, DWARF, and native bootstrap
parity are independently established.  It first exercises the R255 CPU suite
and inherited selected R254 feature audit, without suppressing either output.
"""
from pathlib import Path
import subprocess,sys
ROOT=Path(__file__).resolve().parents[2]

def run(*argv):
    return subprocess.run([str(x) for x in argv],cwd=ROOT,check=False,timeout=90).returncode

def main():
    a=run(sys.executable,ROOT/'tests/r255/test_adaptive_cpu.py')
    if a:
        print('R255 CPU dispatch REGRESSION: retirement prohibited',file=sys.stderr)
        return 2
    b=run(sys.executable,ROOT/'tools/development/r254_retirement_gate.py')
    if b==0:
        print('WARNING: previous gate unexpectedly green; comprehensive parity still unproven',file=sys.stderr)
    print('R255 RETIREMENT RED: selected CPU/feature tests cannot prove full source HIR/SSA, aggregate/FFI, ownership, spilling, DWARF, CPU/QEMU, or bootstrap parity.')
    return 1
if __name__=='__main__':sys.exit(main())
