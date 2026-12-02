#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
python3 -m unittest discover -s tests/r150 -p "test_*.py" -v
