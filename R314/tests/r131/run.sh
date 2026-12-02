#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
python3 tests/r131/test_xmm_pair.py
python3 tests/r130/bridge.py
python3 tests/r124/test_typed_pair.py --cases 60
python3 tests/r123/test_tail.py
printf 'R131 PASS: typed XMM0/XMM1 backend, existing mixed INTEGER/SSE backend, two-GPR type checking, and two-GPR tail calls\n'
