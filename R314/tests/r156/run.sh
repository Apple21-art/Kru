#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p build/r156
./kru bigint53-object build/r156/native.o
ld -shared -z noexecstack -o build/r156/native.so build/r156/native.o
python3 tests/r148/oracle.py build/r156/native.so --division-only
python3 -m unittest tests.r156.test_work tests.r156.test_values -v
python3 tools/development/mutate156.py
