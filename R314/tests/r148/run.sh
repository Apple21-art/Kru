#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p build/r148
for family in math52 bigint53;do
 ./kru "$family-object" "build/r148/$family-pinned.o"
 ld -shared -o "build/r148/$family-pinned.so" "build/r148/$family-pinned.o"
 python3 tests/r148/oracle.py "build/r148/$family-pinned.so"
done
python3 tests/r148/helper.py
python3 tests/r148/guards.py
