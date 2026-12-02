#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap
python3 tests/r136/codegen.py --output evidence/r136/codegen.json
python3 tests/r136/affinity.py
python3 tests/r136/checker_faults.py --output evidence/r136/checker_faults.json
if [[ ${1:-} == --full ]]; then
  python3 tests/r136/model.py --cases 3000 --output evidence/r136/model.json
else
  python3 tests/r136/model.py --cases 100 --output evidence/r136/model_smoke.json
fi
python3 tests/r136/independent_compare.py
python3 tests/r136/independent_checker.py
printf 'R136 PASS: allocation consistency, copy/compare codegen, operand affinity and independent CFG model\n'
