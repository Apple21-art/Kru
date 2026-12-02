#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap
python3 tests/r79/algebra_oracle.py
bash tests/r78/run.sh
bash examples/showcase/run.sh
printf 'R79 native algebra, R78 affine regressions and showcases PASS\n'
