#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap
python3 tests/r135/negative.py --output evidence/r135/negative.json
python3 tests/r135/inline.py
python3 tests/r135/direct_codegen.py
python3 tests/r135/contexts.py --output evidence/r135/contexts.json
python3 tests/r135/aliases.py --output evidence/r135/aliases.json
if [[ ${1:-} == --full ]];then
  python3 tests/r135/rotates.py --output evidence/r135/rotates.json
  python3 tests/r135/differential.py
  python3 tests/r135/fuzz.py
else
  python3 tests/r135/rotates.py --quick --output evidence/r135/rotates_quick.json
  python3 tests/r135/fuzz.py --cases 300 --output evidence/r135/ir_fuzz_smoke.json
fi
printf 'R135 PASS: typed unsigned rotates, register codegen, inlining, library API, malformed IR and context checks\n'
