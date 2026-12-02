#!/usr/bin/env python3
"""Run the maintained payload/domain/normalization assertions on R165 code."""
from pathlib import Path
import os
import complex_support
ROOT=complex_support.ROOT
source=(ROOT/'tests/r164/complex_contract.py').read_text()
source=source.replace("ROOT/'docs/evidence/r164/complex/contract.json'","ROOT/'docs/evidence/r165/complex/contract.json'")
if os.environ.get('KRU_COMPLEX165_MACHINE'):
 source=source.replace('release CLI native Kru via two-GPR pair ABI','release typed-machine plus selected private Machine backend, native two-GPR pair ABI')
exec(compile(source,str(ROOT/'tests/r164/complex_contract.py'),'exec'),{'__name__':'__main__'})
