#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
python3 -m unittest tests.r159.test_budget -v
python3 tests/r159/contracts.py
python3 tests/r159/prove.py
python3 tests/r159/mutate.py
