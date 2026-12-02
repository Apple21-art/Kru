#!/usr/bin/env python3
"""Strict acceptance for the user's goal: no cherry-picked GMP wins."""
import csv,sys
rows=list(csv.DictReader(open(sys.argv[1])))
loss=[]; regress=[]
for r in rows:
    candidate=float(r['candidate_ns']); gmp=float(r['gmp_ns']); original=float(r['baseline_ns'])
    if candidate >= gmp:loss.append((r['operation'],r['divisor_limbs'],candidate/gmp))
    if candidate > original*1.10:regress.append((r['operation'],r['divisor_limbs'],candidate/original))
print(f'GMP gate: {len(rows)-len(loss)}/{len(rows)} workloads faster than GMP')
print(f'Regression gate: {len(regress)} workloads >10% slower than R97')
for name,n,ratio in loss:print(f'GMP FAIL {name} n={n}: {ratio:.2f}x slower')
for name,n,ratio in regress:print(f'REGRESSION {name} n={n}: {ratio:.2f}x slower')
if loss or regress: sys.exit(1)
print('ALL GATES PASS: investigate additional machines and workloads before promotion')
