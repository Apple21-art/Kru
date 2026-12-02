#!/usr/bin/env bash
# Native reconstruction and independent development oracles for R160.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
mkdir -p build/r160-native evidence/r160/science evidence/r160/real
./kru runtime object science160 build/r160-native/science160.o
./kru science160-object build/r160-native/science160-compat.o
cmp build/r160-native/science160.o build/r160-native/science160-compat.o
ld -shared -z noexecstack --build-id=none -o build/r160-native/science160.so build/r160-native/science160.o
python3 tests/r160/test_science.py --library "$PWD/build/r160-native/science160.so"
python3 tests/r160/science_guard_pages.py --library "$PWD/build/r160-native/science160.so"
python3 -m unittest tests.r160.test_discrete tests.r160.test_compact_accuracy -v
python3 tests/r160/test_real.py --cases 8 --modes fast-build build --output evidence/r160/real/suite-results.json
printf 'R160 PASS: source exact/real math, native science ABI, protected spans and pinned native reconstruction\n'
