#!/usr/bin/env python3
"""R256 retirement gate: refuse legacy removal until full-language parity is proven."""
from pathlib import Path
import subprocess, sys
R=Path(__file__).resolve().parents[2]
def run(p):
    try:
        return subprocess.run([sys.executable,str(p)],cwd=R,timeout=180).returncode
    except Exception as ex:
        print(f'RETIREMENT BLOCKED: {p.name}: {ex}',file=sys.stderr)
        return 2
def main():
    if run(R/'tests/r256/test_avx_bulk.py'):
        print('R256 bulk correctness regression: retirement prohibited',file=sys.stderr)
        return 2
    if run(R/'tests/r255/test_adaptive_cpu.py'):
        print('R255 ISA regression: retirement prohibited',file=sys.stderr)
        return 2
    previous=run(R/'tools/development/r254_retirement_gate.py')
    print(f'R256 RETIREMENT RED: selected feature gate exit={previous}; strict source/aggregate/ABI/ownership/spilling/DWARF/full auto-vectorizer/cross-host testing/bootstrap parity not established. Mature compiler retained.')
    return 1
if __name__=='__main__':sys.exit(main())
