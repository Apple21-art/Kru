#!/usr/bin/env bash
# R78: proof-guarded typed affine loop bricks, native output, replay, no host toolchain.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
wd=$(mktemp -d "${TMPDIR:-/tmp}/kru-r78.XXXXXXXX")
trap 'rm -rf -- "$wd"' EXIT
cat > "$wd/affine.kru" <<'KRU'
fn a(n:u64,slope:u64,offset:u64)->u64 {
 var sum:=0u64
 var i:=0u64
 while i<n {sum+=slope*i+offset;i+=1u64}
 ret sum
}
fn b(n:u64,slope:u64,offset:u64)->u64 {
 var sum:=0u64
 var i:=0u64
 while i<n {sum+=offset+i*slope;i+=1u64}
 ret sum
}
fn signed(n:i64,slope:i64,offset:i64)->i64 {
 var sum:=0i64
 var i:=0i64
 while i<n {sum+=(i*slope)+offset;i+=1i64}
 ret sum
}
fn small(n:u32,slope:u32,offset:u32)->u32 {
 var sum:=0u32
 var i:=0u32
 while i<n {sum+=offset+(slope*i);i+=1u32}
 ret sum
}
fn signed32(n:i32,slope:i32,offset:i32)->i32 {
 var sum:=0i32
 var i:=0i32
 while i<n {sum+=slope*i+offset;i+=1i32}
 ret sum
}
fn quadratic(n:u64,slope:u64,offset:u64)->u64 {
 var sum:=0u64
 var i:=0u64
 while i<n {sum+=slope*i*i+offset;i+=1u64}
 ret sum
}
pub fn main()->i32 {
 assert_equal(a(10u64,3u64,7u64),205u64)
 assert_equal(b(10u64,3u64,7u64),205u64)
 assert_equal(a(0u64,17u64,21u64),0u64)
 assert_equal(a(1u64,17u64,21u64),21u64)
 assert_equal(a(1000000000u64,7u64,17u64),3500000013500000000u64)
 assert_equal(a(18446744073709551615u64,7u64,3u64),9223372036854775812u64)
 assert_equal(signed((0i64-3i64),17i64,21i64),0i64)
 assert_equal(signed(10i64,17i64,21i64),975i64)
 assert_equal(signed(9223372036854775807i64,17i64,21i64),(0i64-4611686018427387908i64))
 assert_equal(small(4294967295u32,91u32,97u32),2147483642u32)
 assert_equal(signed32((0i32-40i32),17i32,29i32),0i32)
 assert_equal(signed32(2147483647i32,17i32,29i32),(0i32-1073741836i32))
 assert_equal(quadratic(10u64,3u64,7u64),925u64)
 ret 0
}
KRU
./kru fast-build "$wd/affine.kru" "$wd/direct"
./kru build "$wd/affine.kru" "$wd/linked"
"$wd/direct" && "$wd/linked"
./kru typed-ssa "$wd/affine.kru" "$wd/ir.ssa"
./kru ssa-machine "$wd/ir.ssa" "$wd/ir.mach"
./kru machine-build "$wd/ir.mach" "$wd/replay"
"$wd/replay"
mkdir -p "$wd/blocked"
for t in python python3 gcc cc clang as ld make nasm; do
 printf '#!/bin/sh\nexit 91\n' > "$wd/blocked/$t";chmod +x "$wd/blocked/$t"
done
PATH="$wd/blocked:$PATH" ./kru fast-build "$wd/affine.kru" "$wd/nohost"
"$wd/nohost"
python3 tests/r78/development_oracle.py
printf 'R78 PASS: native affine bricks, four modular scalar widths, signed bounds, fallbacks, SSA replay, no-host toolchain\n'
