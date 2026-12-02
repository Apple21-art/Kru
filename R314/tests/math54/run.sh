#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname -- "$0")/../.."
./kru native-bootstrap
python3 tests/math54/test_integration.py
