#!/usr/bin/env python3
"""Tiny calls must not pay a new large-shape dispatch tax."""
import csv,sys
from pathlib import Path
r=next(r for r in csv.DictReader(Path(sys.argv[1]).open()) if r['operation']=='multiply' and r['dividend_limbs']=='2')
assert float(r['candidate_over_baseline'])<=1.05,('two-limb regression',r)
print('small-call gate PASS',r['candidate_over_baseline'])
