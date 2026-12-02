#!/usr/bin/env python3
"""Strict fail-closed R257 release gate; not a full-language parity proof."""
from pathlib import Path
import subprocess,sys
ROOT=Path(__file__).resolve().parents[2]
def check(script):
    try:
        p=subprocess.run([sys.executable,str(ROOT/script)],cwd=ROOT,input=b'',timeout=180)
        if p.returncode!=0:
            print('R257 retirement blocked by failing suite:',script,file=sys.stderr)
            return False
        return True
    except Exception as err:
        print('R257 retirement blocked by suite timeout/error:',script,err,file=sys.stderr)
        return False

def main():
    for script in ['tests/r257/test_cpu_probe_and_byte_outlining.py',
                   'tests/r256/test_avx_bulk.py',
                   'tests/r255/test_adaptive_cpu.py']:
        if not check(script):return 2
    # Full language/ABI/ownership/debug/bootstrap/spilling equivalence has NOT
    # been proved; a selected 44+1 audit is insufficient to retire old code.
    print('R257 RETIREMENT RED: strict SSA source still rejects nominal aggregate field access;')
    print('full-language HIR/SSA, SysV FFI ABI, ownership, register allocation, DWARF,')
    print('microarchitecture profiling, real old CPU/QEMU, and bootstrap parity unverified.')
    print('Public kru build remains on mature compiler. Do NOT delete or bypass it.')
    return 1
if __name__=='__main__':sys.exit(main())
