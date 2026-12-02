#!/usr/bin/env bash
# Development acceptance: SHA assembly oracle plus syscall-only production builds.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap
python3 tests/r81/sha256_oracle.py
python3 tests/r81/driver_failures.py
python3 tests/r80/compiler_regressions.py
bash tests/r75/run.sh
printf 'R81 PASS: first-party SHA vectors, native verification, fault/tamper rejection, kernel-independent R75 gate\n'
