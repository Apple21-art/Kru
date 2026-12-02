#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap
python3 tests/r137/codegen.py --output evidence/r137/codegen.json
python3 tests/r137/dead_shifts.py
python3 tests/r137/contexts.py --output evidence/r137/contexts.json
python3 tests/r137/review_counts.py
if [[ ${1:-} == --full ]]; then
  python3 tests/r137/matrix.py --output evidence/r137/matrix.json
  python3 tests/r137/differential.py --output evidence/r137/differential.json
else
  python3 tests/r137/matrix.py --quick --output evidence/r137/matrix_smoke.json
fi
printf 'R137 PASS: register shifts,64-bit bitwise operations, full-word models and checked panics\n'
