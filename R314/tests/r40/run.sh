#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
python3 tests/r40/development_capacity.py
bash tests/source37/run.sh
bash tests/r39/run.sh
bash tests/unified37/no_host_tools.sh
printf 'R40 PASS: source capacity, native paths, and host-tool isolation\n'
