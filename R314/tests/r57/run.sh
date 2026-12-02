#!/usr/bin/env bash
# Native syntax, exact i32 values, and reject-without-output regression suite.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap
python3 tests/r57/oracle.py "$@"
