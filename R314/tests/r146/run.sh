#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p build/r146
for family in math52 bigint53;do
 ./kru "$family-object" "build/r146/$family-pinned.o"
 ld -shared -o "build/r146/$family-pinned.so" "build/r146/$family-pinned.o"
 python3 tests/r146/products.py "build/r146/$family-pinned.so"
 python3 tests/r146/padding.py "build/r146/$family-pinned.so"
 ! nm "build/r146/$family-pinned.o" | rg -q kru_ntt146_test_cap
done
python3 tests/r146/fields.py
python3 tests/r146/guards.py
python3 tests/r146/native.py
printf 'R146 PASS: exact transforms, adaptive digits, pinned C ABI, guard pages, errors and ABI\n'
