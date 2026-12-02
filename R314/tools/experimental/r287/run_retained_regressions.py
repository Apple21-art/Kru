#!/usr/bin/env python3
"""Run historical bounded Machine-SSA execution oracles against R287.
Python only orchestrates native assembly executables and checks output.
"""
from pathlib import Path
import sys
here=Path(__file__).resolve().parent
sys.path.insert(0,str(here.parent/'r285'))
import test_liveness,test_rhs_cache
sys.path.insert(0,str(here.parent/'r286'))
import test_dual_rhs
native=here/'kru-ssa-machine-r287'
test_liveness.NEW=native
test_rhs_cache.NEW=native
test_dual_rhs.NEW=native
print('Retained R285 liveness against R287:')
test_liveness.main()
print('Retained R285 RHS oracle against R287:')
test_rhs_cache.main()
print('Retained R286 next-use oracle against R287:')
test_dual_rhs.main()
