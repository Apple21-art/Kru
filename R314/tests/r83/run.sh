#!/usr/bin/env bash
# First-party Kru compilation and execution: no Python, GCC, Clang or host assembler.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r83.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
mkdir "$work/blocked"
for tool in cc gcc clang as ld nasm make python python3;do
  printf '#!/bin/sh\nexit 97\n' > "$work/blocked/$tool"
  chmod +x "$work/blocked/$tool"
done
export PATH="$work/blocked:$PATH"
passed=0
for width in 32 64;do
  for op in rotl rotr popcount clz ctz revbits bswap bitlen;do
    source="tests/r83/fixtures/u${width}-${op}.kru"
    ./kru fast-build "$source" "$work/direct"
    "$work/direct"
    ./kru build "$source" "$work/linked"
    "$work/linked"
    ./kru build "$source" "$work/again"
    cmp "$work/linked" "$work/again"
    passed=$((passed+1))
  done
done
# Verify aliases from multiple modules, including mixed-width returns.
./kru build examples/showcase/13_bit_operations.kru "$work/showcase"
"$work/showcase"
# The grouped-import path should also be accepted, although a large source
# can still exceed the compiler's fixed 511-record IR budget.
cat > "$work/grouped.kru" <<'KRU'
use std::math::u32::bitops as bits;
pub fn main()->i32 {
    assert_equal(bits.rotl(1u32,1u32),2u32)
    ret 0
}
KRU
./kru fast-build "$work/grouped.kru" "$work/grouped"
"$work/grouped"
# One-function project leaves may export exactly their own full namespace,
# but cannot spoof any other library's fully qualified name.
mkdir -p "$work/libs/widgets"
printf 'fn widgets::value()->i32 {ret 42}\n' > "$work/libs/widgets/value.kru"
cat > "$work/leaf.kru" <<'KRU'
use widgets;
pub fn main()->i32 {ret widgets::value()}
KRU
./kru fast-build "$work/leaf.kru" "$work/leaf"
rc=0
"$work/leaf" || rc=$?
[[ $rc == 42 ]]
printf 'fn other::value()->i32 {ret 42}\n' > "$work/libs/widgets/value.kru"
if ./kru fast-build "$work/leaf.kru" "$work/rejected" > "$work/rejected.log" 2>&1; then
  echo 'R83 ERROR: cross-library namespace spoofing was accepted' >&2
  exit 1
fi
grep -q 'cannot declare another library' "$work/rejected.log"
[[ ! -e "$work/rejected" ]]
# Replay the canonical first-party IR for a wide source operation.
./kru typed-ssa tests/r83/fixtures/u64-revbits.kru "$work/source.ssa"
./kru ssa-machine "$work/source.ssa" "$work/source.mach"
./kru machine-build "$work/source.mach" "$work/replay"
"$work/replay"
printf 'R83 PASS: %s functions, native direct/linked/deterministic, grouped leaf imports, SSA replay, no host development toolchain\n' "$passed"
