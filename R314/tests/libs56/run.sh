#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap
python3 tests/libs56/test_aliases.py
python3 tests/libs55/test_libraries.py
