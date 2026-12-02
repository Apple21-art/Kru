#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
python3 tests/r130/bridge.py
python3 tests/r124/test_typed_pair.py --cases 60
python3 tests/r123/test_tail.py
printf 'R130 PASS: mixed RAX/XMM0 ABI bridge, R124 integer pair compatibility, R123 tail calls\n'
