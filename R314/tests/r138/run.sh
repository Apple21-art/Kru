#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap
python3 tests/r138/smoke.py
python3 tests/r138/negative.py
python3 tests/r138/contexts.py
if [[ ${1:-} == --full ]]; then
  python3 tests/r138/independent_review.py
  python3 tests/r138/values.py
  python3 tests/r138/fuzz.py
else
  python3 tests/r138/values.py --quick --output evidence/r138/values_smoke.json
  python3 tests/r138/fuzz.py --cases 300 --output evidence/r138/ir_fuzz_smoke.json
fi
printf 'R138 PASS: eight typed native bit operations, zero semantics, library compatibility and forged-contract rejection\n'
