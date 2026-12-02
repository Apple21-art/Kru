#!/usr/bin/env bash
# Native R87 smoke: verified first-party compilation and explicit size budgets.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r87-native.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
for fixture in 01_mixed_integers 07_signed_constants 09_power_of_two_math 10_constant_division 12_cfg_integer_facts;do
  input="examples/showcase/$fixture.kru"
  [[ -f $input ]] || { echo "missing fixture $input" >&2;exit 1; }
  ./kru fast-build "$input" "$work/$fixture.fast"
  ./kru fast-build "$input" "$work/$fixture.fast2"
  cmp "$work/$fixture.fast" "$work/$fixture.fast2"
  "$work/$fixture.fast"
  ./kru build "$input" "$work/$fixture.linked"
  "$work/$fixture.linked"
done
# R165 incorporates the former shell orchestration and native recovery verifier.
[[ $(wc -c < kru) -le 34816 ]] || { echo 'R87: native CLI exceeded 34 KiB footprint gate' >&2;exit 1; }
[[ $(wc -c < compiler/prebuilt/kru-fused74.elf) -le 98304 ]] || { echo 'R87: fused image exceeded two R0 48 KiB chunks' >&2;exit 1; }
echo 'R87 PASS: native deterministic direct/linked builds; executable and pinned image footprint gates'
