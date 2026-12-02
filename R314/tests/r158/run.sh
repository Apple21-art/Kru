#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
python3 -m unittest tests.r158.test_budget -v
python3 tests/r158/contracts.py
python3 tests/r158/prove.py
python3 tests/r158/mutate.py
