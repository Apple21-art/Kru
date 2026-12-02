#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
python3 -m unittest tests.r155.test_inverse tests.r155.test_leaf tests.r155.test_dispatch -v
python3 tests/r155/guards.py
python3 tools/development/mutate155.py
qemu=${KRU_QEMU153:-$PWD/../dev-qemu153/usr/bin/qemu-x86_64-static}
if [[ -f $qemu ]];then KRU_QEMU153=$qemu python3 tests/r155/cpus.py;fi
