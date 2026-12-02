#!/usr/bin/env python3
"""Measured development gate, deliberately not a portable correctness test."""
import csv,math,sys
rows=[r for r in csv.DictReader(open(sys.argv[1])) if r['operation']=='multiply' and int(r['dividend_limbs'])>=64]
g=math.exp(sum(math.log(float(r['candidate_over_baseline'])) for r in rows)/len(rows));print('dense multiplication geometric candidate/baseline:',g)
if g>.98:raise SystemExit('Reject: no >=2% aggregate measured multiplication improvement')
