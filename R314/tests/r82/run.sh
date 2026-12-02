#!/usr/bin/env bash
# Development differential/model controls, then native compilation with host tools blocked.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap
python3 tests/r82/cfg_oracle.py
python3 tests/r82/random_cfg.py
python3 tests/r82/check_controls.py
if python3 -c 'import z3' >/dev/null 2>&1;then
  python3 tests/r82/prove_bricks.py
else
  echo 'Optional Z3 proof rerun skipped: install tests/r82/requirements-dev.txt; recorded SMT obligations are shipped'
fi
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r82.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
mkdir "$work/blocked"
for tool in cc gcc clang as ld nasm make python python3;do
  printf '#!/bin/sh\nexit 97\n' > "$work/blocked/$tool"
  chmod +x "$work/blocked/$tool"
done
export PATH="$work/blocked:$PATH"
source=examples/showcase/12_cfg_integer_facts.kru
./kru fast-build "$source" "$work/direct"
"$work/direct"
./kru build "$source" "$work/linked"
"$work/linked"
./kru build "$source" "$work/again"
cmp "$work/linked" "$work/again"
./kru typed-ssa "$source" "$work/ir.ssa"
./kru ssa-machine "$work/ir.ssa" "$work/ir.mach"
./kru machine-build "$work/ir.mach" "$work/replayed"
"$work/replayed"
printf 'R82 PASS: CFG facts,512 seeded programs,negative/budget controls,native direct/linked/deterministic/replay,no host toolchain\n'
