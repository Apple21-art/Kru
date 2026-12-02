#!/usr/bin/env python3
"""Strict, intentionally failing acceptance gate: candidate < GMP on every workload.
A test run must never be marketed as broad victory while this returns nonzero.
"""
import csv,sys
with open(sys.argv[1],newline='') as f:
 rows=list(csv.DictReader(f))
loss=[r for r in rows if float(r['candidate_ns'])>=float(r['gmp_ns'])]
print(f"GMP gate: {len(rows)-len(loss)}/{len(rows)} operations faster than GMP")
for r in loss:
 print(f"  LOSS {r['operation']} n={r['dividend_limbs']}: {float(r['candidate_ns'])/float(r['gmp_ns']):.2f}x slower")
if loss:sys.exit(1)
