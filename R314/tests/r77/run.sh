#!/usr/bin/env bash
# R77 first-party induction-sum acceptance, no host compiler in the pipeline.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
wd=$(mktemp -d "${TMPDIR:-/tmp}/kru-r77.XXXXXXXX")
trap 'rm -rf -- "$wd"' EXIT
cat >"$wd/indices.kru" <<'KRU'
fn u64sum(n:u64)->u64 {
 var sum:=0u64
 var i:=0u64
 while i<n {sum+=i;i+=1u64}
 ret sum
}
fn i64sum(n:i64)->i64 {
 var sum:=0i64
 var i:=0i64
 while i<n {sum+=i;i+=1i64}
 ret sum
}
fn u32sum(n:u32)->u32 {
 var sum:=0u32
 var i:=0u32
 while i<n {sum+=i;i+=1u32}
 ret sum
}
fn i32sum(n:i32)->i32 {
 var sum:=0i32
 var i:=0i32
 while i<n {sum+=i;i+=1i32}
 ret sum
}
fn nontarget(n:u64)->u64 {
 var sum:=0u64
 var i:=0u64
 while i<n {sum+=i+1u64;i+=1u64}
 ret sum
}
fn mixed(n:i32)->u64 {
 var sum:=0u64
 var i:=0i32
 while i<n {
   sum+=7u64
   i+=1i32
 }
 ret sum
}
pub fn main()->i32 {
 assert_equal(u64sum(10u64),45u64)
 assert_equal(u64sum(1000000000u64),499999999500000000u64)
 assert_equal(u64sum(18446744073709551615u64),9223372036854775809u64)
 assert_equal(i64sum(10i64),45i64)
 assert_equal(i64sum((0i64-10i64)),0i64)
 assert_equal(i64sum(9223372036854775807i64),4611686018427387905i64)
 assert_equal(u32sum(1000000000u32),3051657984u32)
 assert_equal(u32sum(4294967295u32),2147483649u32)
 assert_equal(i32sum((0i32-10i32)),0i32)
 assert_equal(i32sum(2147483647i32),1073741825i32)
 assert_equal(nontarget(10u64),55u64)
 assert_equal(mixed(10i32),70u64)
 ret 0
}
KRU
./kru fast-build "$wd/indices.kru" "$wd/fast"
./kru build "$wd/indices.kru" "$wd/linked"
"$wd/fast"
"$wd/linked"
./kru typed-ssa "$wd/indices.kru" "$wd/indices.ssa"
./kru ssa-machine "$wd/indices.ssa" "$wd/indices.mach"
./kru machine-build "$wd/indices.mach" "$wd/replay"
"$wd/replay"
mkdir -p "$wd/blocked"
for exe in gcc clang cc as ld nasm make python python3; do
 printf '#!/bin/sh\nexit 97\n' >"$wd/blocked/$exe"
 chmod +x "$wd/blocked/$exe"
done
PATH="$wd/blocked:$PATH" ./kru fast-build "$wd/indices.kru" "$wd/nohost"
"$wd/nohost"
echo 'R77 PASS: exact scalar induction sum (4 integer types), extreme bounds, negative/zero trip, SSA replay and no-host compilation'
