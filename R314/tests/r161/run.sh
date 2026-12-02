#!/usr/bin/env bash
# Maintained released-image regressions; development originators are separate.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
python3 tests/r161/frontend_capacity.py --frontend "$PWD/compiler/prebuilt/kru-source37.elf"
python3 tests/r161/ssa_capacity.py --stage "$PWD/compiler/prebuilt/kru-ssa37.elf"
python3 tests/r161/ssa_semantics.py --stage "$PWD/compiler/prebuilt/kru-ssa37.elf"
python3 tests/r161/ssa_boundaries.py --stage "$PWD/compiler/prebuilt/kru-ssa37.elf"
python3 tests/r161/backend_capacity.py --released --report evidence/r161/backend_released.json
python3 tests/r161/test_capacity.py
python3 tests/r161/cli_capacity.py
printf 'R161 PASS: large source/math composition, replay, native backend/link bounds and atomic rejection\n'
