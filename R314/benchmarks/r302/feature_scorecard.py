#!/usr/bin/env python3
"""Coefficient-family performance, separately scoped from the broad scorecard."""
import scorecard as bench
from feature_cases import cases
if __name__=='__main__':
 bench.cases=cases;bench.SAMPLES=16
 bench.main('R302-Constant-Multiply-Scorecard.json','Twenty-two u32/u64 coefficient-family recurrences with full-word expected values, including zero/one/negative and deliberately retained IMUL; all results must be (19, empty stdout).')
