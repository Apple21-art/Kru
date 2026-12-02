#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
# The native compiler is strictly pinned, and its assembly ledger reproduces
# the released bytes. The Python oracles are only development-time tests.
python3 tests/r123/test_tail.py
python3 tests/r123/stress.py --cases 400 --seed 1230007
# Verify that scalar source builds remain byte-identical between the fused
# fast path and the independent typed SSA -> Machine replay.
w=$(mktemp -d "${TMPDIR:-/tmp}/kru-r123.XXXXXXXX")
trap 'rm -rf -- "$w"' EXIT
for f in benchmarks/r119/sources/*.kru; do
  name=${f##*/};name=${name%.kru}
  env -i PATH=/nonexistent "$PWD/kru" fast-build "$PWD/$f" "$w/$name.direct"
  ./kru typed-ssa "$f" "$w/$name.ssa"
  compiler/prebuilt/kru-ssa37.elf < "$w/$name.ssa" > "$w/$name.mach"
  env -i PATH=/nonexistent "$PWD/compiler/prebuilt/kru-machine37.elf" < "$w/$name.mach" > "$w/$name.replay"
  cmp "$w/$name.direct" "$w/$name.replay"
done
bash tests/r122/run.sh >/dev/null
printf 'R123 PASS: direct two-GPR sibling-tail lowering, 400 spill/ABI stress cases, six source/SSA/ELF parity fixtures, R122 compatibility, native bootstrap\n'
