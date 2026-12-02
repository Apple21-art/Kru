#!/usr/bin/env bash
# R72 maintained native acceptance: 2- and 3-term exact modular counted reduction.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
wd=$(mktemp -d "${TMPDIR:-/tmp}/kru-r72.XXXXXXXX")
trap 'rm -rf -- "$wd"' EXIT
cat > "$wd/reduced.kru" <<'KRU'
fn triple(a:u64,b:u64,c:u64,n:u64)->u64 {
 var sum:=0u64
 var i:=0u64
 while i<n {
  let p:=a*b
  let q:=p+c
  let r:=q-b
  sum+=p
  sum+=q
  sum+=r
  i+=1u64
 }
 ret sum
}
fn double(a:u32,b:u32,n:u32)->u32 {
 var sum:=0u32
 var i:=0u32
 while i<n {let p:=a*b;let q:=a+b;sum+=p;sum+=q;i+=1u32}
 ret sum
}
fn signed(a:i64,b:i64,c:i64,n:i64)->i64 {
 var sum:=0i64
 var i:=0i64
 while i<n {let p:=a*b;let q:=p+c;let r:=q-b;sum+=p;sum+=q;sum+=r;i+=1i64}
 ret sum
}
pub fn main()->i32 {
 assert_equal(triple(7u64,9u64,11u64,10u64),2020u64)
 assert_equal(triple(7u64,9u64,11u64,0u64),0u64)
 assert_equal(triple(7u64,9u64,11u64,1000000000u64),202000000000u64)
 assert_equal(double(7u32,9u32,1000000000u32),1690588672u32)
 assert_equal(signed(7i64,9i64,11i64,(0i64-8i64)),0i64)
 assert_equal(signed(7i64,9i64,11i64,20i64),4040i64)
 ret 0
}
KRU
# 79 * 1_000_000_000 mod 2^32 = 1690588672
./kru build "$wd/reduced.kru" "$wd/reduced.elf"
"$wd/reduced.elf"
./kru typed-ssa "$wd/reduced.kru" "$wd/reduced.ssa"
./kru ssa-machine "$wd/reduced.ssa" "$wd/reduced.mach"
./kru machine-build "$wd/reduced.mach" "$wd/replay.elf"
"$wd/replay.elf"
cat >"$wd/zero.kru" <<'KRU'
fn guard(a:u64,b:u64,n:u64)->u64 {
 var sum:=0u64
 var i:=0u64
 while i<n {let p:=a/b;let q:=a+b;sum+=p;sum+=q;i+=1u64}
 ret sum
}
pub fn main()->i32 {assert_equal(guard(9u64,0u64,0u64),0u64);ret 0}
KRU
./kru build "$wd/zero.kru" "$wd/zero.elf"
"$wd/zero.elf"
mkdir "$wd/block"
for cmd in cc gcc clang as ld nasm make python python3;do
 printf '#!/bin/sh\nexit 97\n' >"$wd/block/$cmd"
 chmod +x "$wd/block/$cmd"
done
PATH="$wd/block:$PATH" ./kru build "$wd/reduced.kru" "$wd/nohost.elf"
"$wd/nohost.elf"
echo 'R72 PASS: 2-/3-term counted reductions, signed/unsigned, large bounds, zero-trip panic, SSA replay, no host compiler'
