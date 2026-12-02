#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap
python3 tests/r134/driver_inputs.py --output evidence/r134/driver_inputs.json
python3 tests/r134/driver_inputs.py --legacy --output evidence/r134/driver_inputs_legacy.json
python3 tests/r134/import_seams.py --output evidence/r134/import_seams.json
python3 tests/r134/contexts.py --output evidence/r134/contexts.json
python3 tests/r134/driver_interactions.py
if [[ ${1:-} == --full ]];then
  python3 tests/r134/signed_division.py --output evidence/r134/signed_division.json
  python3 tests/r134/stress.py
else
  python3 tests/r134/signed_division.py --quick --output evidence/r134/signed_quick.json
  python3 tests/r134/stress.py --source-cases 500 --ir-cases 300 --model-cases 100 --output evidence/r134/stress_smoke.json
fi
printf 'R134 PASS: source identity guards, bounded import scanner, signed reciprocal codegen and deterministic stress\n'
