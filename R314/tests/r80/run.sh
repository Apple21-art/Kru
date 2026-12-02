#!/usr/bin/env bash
# Native acceptance, including builds with host development tools forbidden.
set -euo pipefail
cd "$(dirname "$0")/../.."
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r80.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
./kru native-bootstrap
mkdir "$work/blocked"
for tool in cc gcc clang as ld nasm make python python3;do
  printf '#!/bin/sh\necho "forbidden development tool" >&2\nexit 97\n' > "$work/blocked/$tool"
  chmod +x "$work/blocked/$tool"
done
export PATH="$work/blocked:$PATH"
passed=0
for source in tests/r80/fixtures/*.kru;do
  ./kru fast-build "$source" "$work/direct"
  "$work/direct"
  ./kru build "$source" "$work/linked"
  "$work/linked"
  ./kru build "$source" "$work/again"
  cmp "$work/linked" "$work/again"
  ./kru typed-ssa "$source" "$work/typed.ssa"
  ./kru ssa-machine "$work/typed.ssa" "$work/typed.mach"
  ./kru machine-build "$work/typed.mach" "$work/replay"
  "$work/replay"
  passed=$((passed+1))
done
./kru build examples/showcase/11_integer_library.kru "$work/showcase"
"$work/showcase"
# The legacy Codex import spelling must name the same editable library.
sed 's/use std::/use kru::/' tests/r80/fixtures/i64-saturating.kru > "$work/legacy.kru"
./kru build "$work/legacy.kru" "$work/legacy"
"$work/legacy"
traps=0
expect_panic() {
  local import=$1 expression=$2 rc=0
  printf 'use %s as lib;\npub fn main()->i32 {let result := %s;ret 0}\n' "$import" "$expression" > "$work/trap.kru"
  ./kru build "$work/trap.kru" "$work/trap"
  "$work/trap" > "$work/stdout" 2> "$work/stderr" || rc=$?
  [[ $rc == 101 ]]
  [[ ! -s $work/stdout ]]
  grep -q '^kru:' "$work/stderr"
  traps=$((traps+1))
}
for typ in i32 u32 i64 u64;do
  for operation in div_floor div_euclid rem_euclid;do
    expect_panic "std::math::$typ::division" "lib.$operation(1$typ,0$typ)"
    case "$typ" in
      i32) expect_panic "std::math::$typ::division" "lib.$operation((-2147483647i32-1i32),-1i32)" ;;
      i64) expect_panic "std::math::$typ::division" "lib.$operation((-9223372036854775807i64-1i64),-1i64)" ;;
    esac
  done
done
expect_panic std::math::i32::isqrt 'lib(-1i32)'
expect_panic std::math::i64::isqrt 'lib(-1i64)'
printf 'R80 PASS: %s family fixtures, direct/linked/deterministic/SSA replay; %s status-101 panics; aliases; legacy imports; host development tools blocked\n' "$passed" "$traps"
