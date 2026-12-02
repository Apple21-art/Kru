#!/usr/bin/env python3
"""Resource/performance acceptance, not an exact encoding test."""
import csv,sys
from pathlib import Path
rows=list(csv.DictReader(Path(sys.argv[1]).open()))
r=next(r for r in rows if r['operation']=='multiply' and r['dividend_limbs']=='1')
ratio=float(r['candidate_over_baseline'])
assert ratio<0.90,('single-limb public-call improvement must exceed10%',ratio)
print('one-limb public performance gate PASS',ratio)
