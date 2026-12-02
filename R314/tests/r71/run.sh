#!/usr/bin/env bash
# R71 independent native acceptance: repeated invariant expression/copy hoists.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
wd=$(mktemp -d "${TMPDIR:-/tmp}/kru-r71.XXXXXXXX")
trap 'rm -rf -- "$wd"' EXIT
cat >"$wd/chain.kru" <<'KRU'
fn multi(a:u64,b:u64,c:u64,n:u64)->u64 {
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
fn independent(a:i64,b:i64,c:i64,n:i64)->i64 {
 var sum:=0i64
 var i:=0i64
 while i<n {
   let p:=a*b
   let q:=b+c
   let r:=c-a
   sum+=p
   sum+=q
   sum+=r
   i+=1i64
 }
 ret sum
}
fn two_loops(a:u32,b:u32,n:u32)->u32 {
 var sum:=0u32
 var i:=0u32
 while i<n {let p:=a*b;let q:=a+b;sum+=p;sum+=q;i+=1u32}
 var j:=0u32
 while j<n {let p:=a*b;let q:=a+b;sum+=p;sum+=q;j+=1u32}
 ret sum
}
pub fn main()->i32 {
 assert_equal(multi(7u64,9u64,11u64,10u64),2020u64)
 assert_equal(multi(7u64,9u64,11u64,0u64),0u64)
 assert_equal(independent(7i64,9i64,11i64,10i64),870i64)
 assert_equal(independent(7i64,9i64,11i64,(0i64-8i64)),0i64)
 assert_equal(two_loops(7u32,9u32,100u32),15800u32)
 ret 0
}
KRU
# 7*9=63; q=74; r=65 => 202 per iteration
# two_loops adds (63+16)*2 per step = 15800
./kru build "$wd/chain.kru" "$wd/chain.elf"
"$wd/chain.elf"
./kru typed-ssa "$wd/chain.kru" "$wd/chain.ssa"
./kru ssa-machine "$wd/chain.ssa" "$wd/chain.machine"
./kru machine-build "$wd/chain.machine" "$wd/replayed.elf"
"$wd/replayed.elf"
cat >"$wd/zero.kru" <<'KRU'
fn guard(a:u64,b:u64,n:u64)->u64 {
 var x:=0u64
 var i:=0u64
 while i<n {let p:=a*b;let q:=a/b;x+=p;x+=q;i+=1u64}
 ret x
}
pub fn main()->i32 {
 assert_equal(guard(99u64,0u64,0u64),0u64)
 ret 0
}
KRU
./kru build "$wd/zero.kru" "$wd/zero.elf"
"$wd/zero.elf"
mkdir "$wd/block"
for cmd in cc gcc clang as ld nasm make python python3; do
 printf '#!/bin/sh\nexit 97\n' >"$wd/block/$cmd"
 chmod +x "$wd/block/$cmd"
done
PATH="$wd/block:$PATH" ./kru build "$wd/chain.kru" "$wd/nohost.elf"
"$wd/nohost.elf"
echo 'R71 PASS: multi-invariant LICM, dependent copies, multiple loops, zero-trip safety, SSA replay, no host compiler'
