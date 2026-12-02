#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
python3 -m unittest discover -s tests/r151 -p "test_*.py" -v
python3 tests/r151/prove.py
python3 tools/development/mutate151.py
