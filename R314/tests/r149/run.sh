#!/usr/bin/env bash
# R149 development qualification. Python is NOT used by production ./kru.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
python3 -m unittest discover -s tests/r149 -p 'test_*.py' -v
printf 'R149 PASS: function-local SSA container, two typed generations, 50-fixture round-trip, native replay, atomic CLI failures\n'
