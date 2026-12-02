#!/usr/bin/env python3
"""Run existing R285 correctness suites against the R286 native emitter.
This is an offline test harness, not a compiler dependency.
"""
from pathlib import Path
import sys
here=Path(__file__).resolve().parent
sys.path.insert(0,str(here.parent/'r285'))
import test_liveness
import test_rhs_cache
new=here/'kru-ssa-machine-r286'
test_liveness.NEW=new
test_rhs_cache.NEW=new
print('R285 liveness suite on R286:')
test_liveness.main()
print('R285 RHS cache suite on R286:')
test_rhs_cache.main()
