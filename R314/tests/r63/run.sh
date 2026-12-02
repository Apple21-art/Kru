#!/usr/bin/env bash
# R63: first-party native compilation with the exact magic quotient selector.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r63.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
check() {
 local name=$1 code=$2
 printf '%s\n' "$code" > "$work/$name.kru"
 ./kru build "$work/$name.kru" "$work/$name" >/dev/null
 "$work/$name" > "$work/stdout" 2> "$work/stderr"
}
check nonpower3 'pub fn main(x:i32)->i32{let n:=18446744073709551615u64;assert_equal(n/3u64,6148914691236517205u64);assert_equal(n%3u64,0u64);ret 0}'
check nonpower7 'pub fn main(x:i32)->i32{let n:=18446744073709551615u64;assert_equal(n/7u64,2635249153387078802u64);assert_equal(n%7u64,1u64);ret 0}'
check nonpower1000 'pub fn main(x:i32)->i32{let n:=18446744073709551615u64;assert_equal(n/1000u64,18446744073709551u64);assert_equal(n%1000u64,615u64);ret 0}'
# Retain the prior native no-host tools and exceptional signed panic checks.
bash tests/r62/run.sh >/dev/null
echo 'R63 production magic-quotient smoke PASS'
