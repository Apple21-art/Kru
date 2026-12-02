#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap
bash tests/r140/bootstrap_failure.sh
python3 tests/r140/bootstrap_race.py --rounds 1 --workers 4 --output evidence/r140/bootstrap_race_smoke.json
python3 tests/r140/kernel.py
python3 tests/r140/null_spans.py
python3 tests/r140/size_gate.py
if [[ ${1:-} == --full ]];then
 python3 tests/r140/bootstrap_race.py
 KRU_MATH52_SKIP_BENCH=1 bash tests/math52/run.sh
 bash tests/bigint53/run.sh
fi
printf 'R140 PASS: native carry kernel, bounded writes, atomic cache and invalid-span rejection\n'
