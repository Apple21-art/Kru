#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
python3 tests/r129/matrix.py
python3 tests/r128/matrix.py
python3 tests/r127/matrix.py
python3 tests/r124/test_typed_pair.py --cases 60
python3 tests/r123/test_tail.py
bash tests/r117/run.sh >/dev/null
bash tests/r118/run.sh >/dev/null
bash tests/r120/run.sh >/dev/null
bash tests/r121/run.sh >/dev/null
printf 'R129 PASS: mixed-width source returns and historical ABI regressions\n'
