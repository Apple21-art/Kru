#!/usr/bin/env bash
# Kru R61: constant power-of-two arithmetic, still using the first-party stages.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r61.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
run(){
  local name=$1 source=$2
  printf '%s\n' "$source" > "$work/$name.kru"
  ./kru build "$work/$name.kru" "$work/$name" >/dev/null
  "$work/$name" >"$work/stdout" 2>"$work/stderr"
}
run signed-i32 'pub fn main(x:i32)->i32{let n:=x-34;assert_equal(n/8,-4);assert_equal(n%8,-1);assert_equal(n/1,n);assert_equal(n%1,0);ret 0}'
run signed-i64 'pub fn main(x:i32)->i32{let n:=cast<i64>(x)-34i64;assert_equal(n/8i64,-4i64);assert_equal(n%8i64,-1i64);ret 0}'
run unsigned-i64 'pub fn main(x:i32)->i32{let n:=18446744073709551615u64;assert_equal(n/1024u64,18014398509481983u64);assert_equal(n%1024u64,1023u64);ret 0}'
run signed-mul 'pub fn main(x:i32)->i32{let n:=x-10;assert_equal(n*16,-144);assert_equal(n*1,n);let big:=1073741824;assert_equal(big*4,0);ret 0}'
run unsigned-mul 'pub fn main(x:i32)->i32{let n:=cast<u64>(x)*1073741824u64;assert_equal(n*16u64,17179869184u64);ret 0}'
run irregular-div 'pub fn main(x:i32)->i32{let n:=x-34;assert_equal(n/7,-4);assert_equal(n%7,-5);assert_equal(n/(-8),4);assert_equal(n%(-8),-1);ret 0}'
# Checked arithmetic remains observable: no optimizing away the zero divisor.
printf '%s\n' 'pub fn main(x:i32)->i32{ret x/0}' > "$work/zero.kru"
./kru build "$work/zero.kru" "$work/zero"
rc=0; "$work/zero" >"$work/stdout" 2>"$work/stderr" || rc=$?
[[ $rc == 101 ]] && grep -q 'kru:' "$work/stderr" || { echo 'R61 FAIL: zero divisor no longer produces Codex panic' >&2;exit 1; }
# No host compiler is allowed while executing the production compiler.
mkdir -p "$work/blocked"
for t in gcc clang cc as ld python python3 make nasm;do
 printf '#!/bin/sh\nexit 97\n' > "$work/blocked/$t";chmod +x "$work/blocked/$t"
done
PATH="$work/blocked:$PATH" ./kru build "$work/signed-i32.kru" "$work/nohost"
"$work/nohost"
echo 'R61 native PASS: signed/unsigned division, remainder, modular strength-reduced multiplication, exceptional cases and compiler without host tools'
