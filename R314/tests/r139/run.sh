#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap
python3 tests/r139/optimization.py
python3 tests/r139/contexts.py
if [[ ${1:-} == --full ]];then
 python3 tests/r139/values.py
 python3 tests/r139/fuzz.py
else
 python3 tests/r139/values.py --quick --output evidence/r139/values_smoke.json
 python3 tests/r139/fuzz.py --cases 300 --output evidence/r139/ir_fuzz_smoke.json
fi
printf 'R139 PASS: bounded count casts, exact graph cloning, compact predecessor iteration\n'
