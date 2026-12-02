#!/usr/bin/env python3
"""Structured same-formula comparison; cannot be substituted for dense gate."""
import csv,math,sys
from pathlib import Path
rows=list(csv.DictReader(Path(sys.argv[1]).open()));ratio=math.exp(sum(math.log(float(r['candidate_over_baseline'])) for r in rows)/len(rows))
assert ratio<0.9,('same-identity GMP large family must improve >=10%',ratio)
print('same-identity gate PASS',ratio)
