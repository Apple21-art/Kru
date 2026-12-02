#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
bash tests/r146/run.sh
for family in math52 bigint53;do
 python3 tests/r147/lowmem.py "build/r146/$family-pinned.so"
 python3 tests/r147/workspace.py "build/r146/$family-pinned.so"
done
python3 tests/r147/lowguards.py
printf 'R147 PASS: wider exact fields, padding bounds and lower-memory profile\n'
