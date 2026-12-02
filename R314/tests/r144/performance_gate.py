#!/usr/bin/env python3
"""Prespecified large-family speed gate; no selected tiny workload substitutes."""
import csv,math,sys
from pathlib import Path
family={512,513,1024,2048,4096,8191,8192,8209,10001,12001,16384}
rows=[r for r in csv.DictReader(Path(sys.argv[1]).open()) if r['operation']=='multiply' and int(r['dividend_limbs']) in family]
assert len(rows)==len(family),('missing large-family measurements',len(rows))
ratio=math.exp(sum(math.log(float(r['candidate_over_baseline'])) for r in rows)/len(rows))
assert ratio<=0.90,('reject: large-family time ratio must be <=0.90',ratio)
print('large family gate PASS',ratio)
