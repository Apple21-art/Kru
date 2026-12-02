#!/usr/bin/env bash
# R62, source-level native tests. No host C compiler, Python or assembler.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r62.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
build_run() {
  local name=$1 source=$2
  printf '%s\n' "$source" > "$work/$name.kru"
  ./kru build "$work/$name.kru" "$work/$name" >/dev/null
  "$work/$name" > "$work/stdout" 2> "$work/stderr"
}
build_run u64-reciprocal 'pub fn main(x:i32)->i32{let n:=18446744073709551615u64;assert_equal(n/3u64,6148914691236517205u64);assert_equal(n%10u64,5u64);assert_equal(n/2147483647u64,8589934596u64);ret 0}'
build_run i32-negative 'pub fn main(x:i32)->i32{let n:=x-34;assert_equal(n/(-8),4);assert_equal(n%(-8),-1);assert_equal(n/(-1),33);ret 0}'
build_run i64-negative 'pub fn main(x:i32)->i32{let n:=cast<i64>(x)-34i64;assert_equal(n/(-16i64),2i64);assert_equal(n%(-16i64),-1i64);ret 0}'
# Exceptional behavior must be unchanged by strength reduction.
printf '%s\n' 'pub fn main(x:i32)->i32{let n:=0i64-9223372036854775807i64-1i64;let q:=n/(-1i64);ret cast<i32>(q)}' > "$work/signed-overflow.kru"
./kru build "$work/signed-overflow.kru" "$work/signed-overflow" >/dev/null
rc=0; "$work/signed-overflow" > "$work/stdout" 2> "$work/stderr" || rc=$?
[[ $rc == 101 ]] && grep -q 'kru:' "$work/stderr" || { echo 'R62 FAIL: MIN/-1 checked panic lost' >&2;exit 1; }
# The ordinary Kru build must never shell out to host compiler toolchains.
mkdir -p "$work/blocked"
for t in gcc clang cc as ld python python3 make nasm; do
 printf '#!/bin/sh\nexit 97\n' > "$work/blocked/$t"
 chmod +x "$work/blocked/$t"
done
PATH="$work/blocked:$PATH" ./kru build "$work/u64-reciprocal.kru" "$work/nohost" >/dev/null
"$work/nohost"
echo 'R62 native PASS: reciprocal u64 / and %, negative signed divisors, MIN/-1 panic, compiler without host tools'
