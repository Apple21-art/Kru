#!/usr/bin/env bash
# R47 development-only independent verification. Normal Kru compiler builds
# require neither Python nor GCC; these programs are comparison oracles.
set -euo pipefail
cd -- "$(dirname -- "$0")/../.."
./kru native-bootstrap
python3 tests/r47/test_guards.py
if [[ ${1:-} == --full ]]; then
  python3 tests/r47/full_width_oracle.py --random 120 --long --json evidence/r47/full_width.json
  python3 tests/r47/bench_odd.py --trials 19 --out evidence/r47/paired.json
else
  python3 tests/r47/full_width_oracle.py --random 20 --json evidence/r47/full_width_smoke.json
fi
printf 'R47 bounded guard and full-width differential PASS\n'
