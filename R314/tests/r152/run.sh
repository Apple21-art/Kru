#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru runtime object linalg152 build/linalg152.o
python3 -m unittest tests.r152.test_matrix -v
python3 tests/r152/invariants.py
python3 tests/r152/platform_checks.py
python3 tools/development/mutate152.py
bash tests/r152/no_host.sh
