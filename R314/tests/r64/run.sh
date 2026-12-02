#!/usr/bin/env bash
# Executable source and ABI smoke. Normal build does not use a host compiler.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r64.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
cat > "$work/one-million.kru" <<'KRU'
fn down(n:i64)->i64 {
  if n==0i64 {ret 42i64}
  ret down(n-1i64)
}
pub fn main()->i32 {
  assert_equal(down(1000000i64),42i64)
  ret 0
}
KRU
./kru build "$work/one-million.kru" "$work/one-million.elf" >/dev/null
(ulimit -s 1024; "$work/one-million.elf")
# The source-level typed ABI and semantics survive across two-arg tail calls.
cat > "$work/two.kru" <<'KRU'
fn finish(a:u64,b:u64)->u64 {ret a*5u64+b*3u64}
fn intermediate(a:u64,b:u64)->u64 {
  if a==0u64 {ret 17u64}
  ret finish(a+7u64,b+11u64)
}
pub fn main()->i32 {
  assert_equal(intermediate(0u64,9u64),17u64)
  assert_equal(intermediate(5u64,10u64),123u64)
  ret 0
}
KRU
./kru build "$work/two.kru" "$work/two.elf" >/dev/null
"$work/two.elf"
# Preserve the compiler's usual no-host-build requirement.
mkdir "$work/blocked"
for tool in cc gcc clang python python3 make as ld nasm;do
  printf '#!/bin/sh\nexit 97\n' > "$work/blocked/$tool"
  chmod +x "$work/blocked/$tool"
done
PATH="$work/blocked:$PATH" ./kru build "$work/two.kru" "$work/no-host.elf" >/dev/null
"$work/no-host.elf"
echo 'R64 native PASS: million-call stack-constant recursion, two-arg sibling calls and no-host build'
