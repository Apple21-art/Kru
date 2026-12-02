#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p build/r157
./kru bigint53-object build/r157/test-pinned.o
KRU157_OBJECT=$PWD/build/r157/test-pinned.o python3 tests/r157/helper.py
python3 tests/r157/guards.py
python3 tests/r157/prove.py
python3 tests/r157/metadata.py
python3 tests/r157/mutate.py
qemu=${KRU_QEMU153:-$PWD/../dev-qemu153/usr/bin/qemu-x86_64-static}
if [[ -f $qemu ]];then KRU_QEMU153=$qemu python3 tests/r157/cpus.py; python3 tests/r157/native_link.py;fi
