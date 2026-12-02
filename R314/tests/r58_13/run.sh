#!/usr/bin/env bash
# R58.13 signed, type-checked, freestanding compile-time constants.
set -euo pipefail
cd "$(dirname "$0")/../.."
w=$(mktemp -d "${TMPDIR:-/tmp}/kru-r5813.XXXXXXXX")
trap 'rm -rf -- "$w"' EXIT
mkdir "$w/blocked"
for cmd in cc gcc clang as ld nasm make python python3; do
  printf '#!/bin/sh\nexit 97\n' >"$w/blocked/$cmd"
  chmod +x "$w/blocked/$cmd"
done
export PATH="$w/blocked:$PATH"
pass=0;reject=0
ok() {
  local name=$1 code=$2 expected=${3:-42} got=0
  printf '%s\n' "$code" >"$w/input.kru"
  if ! ./kru build "$w/input.kru" "$w/main.elf" >"$w/out" 2>"$w/err"; then
    echo "FAIL $name: compiler rejected valid program" >&2;cat "$w/err" >&2;exit 1
  fi
  "$w/main.elf" > /dev/null 2>&1 || got=$?
  [[ $got -eq $expected ]] || { echo "FAIL $name: native status $got != $expected" >&2;exit 1; }
  pass=$((pass+1))
}
no() {
  local name=$1 code=$2
  printf '%s\n' "$code" >"$w/input.kru"
  printf 'ORIGINAL-ELF' >"$w/main.elf"
  if ./kru build "$w/input.kru" "$w/main.elf" >"$w/out" 2>"$w/err"; then
    echo "FAIL $name: invalid source compiled" >&2;exit 1
  fi
  [[ $(cat "$w/main.elf") == ORIGINAL-ELF ]] || { echo "FAIL $name: existing ELF overwritten" >&2;exit 1; }
  reject=$((reject+1))
}
ok signed-i32 'const N:i32:=comptime{-42} pub fn main()->i32{if N == -42{ret 42} ret 1}'
ok signed-i32-min 'const N:i32:=comptime{-2147483648} pub fn main()->i32{if N < 0{ret 42} ret 1}'
ok signed-i32-max 'const N:i32:=comptime{2147483647} pub fn main()->i32{if N > 0{ret 42} ret 1}'
ok signed-i64-min 'const N:i64:=comptime{-9223372036854775808} pub fn main()->i32{if N < 0i64{ret 42} ret 1}'
ok signed-i64-max 'const N:i64:=comptime{9223372036854775807} pub fn main()->i32{if N > 0i64{ret 42} ret 1}'
ok signed-chain 'const A:i64:=comptime{-5000000000} const B:i64:=comptime{A + 5000000042} pub fn main()->i32{ret cast<i32>(B)}'
ok signed-sub 'const N:i64:=comptime{20-62} pub fn main()->i32{if N == -42i64{ret 42} ret 1}'
ok signed-mul 'const N:i64:=comptime{-7*6} pub fn main()->i32{if N == -42i64{ret 42} ret 1}'
ok signed-div 'const N:i64:=comptime{-168/4} pub fn main()->i32{if N == -42i64{ret 42} ret 1}'
ok signed-rem 'const N:i64:=comptime{-170%64} pub fn main()->i32{if N == -42i64{ret 42} ret 1}'
ok signed-arshift 'const N:i64:=comptime{-168>>2} pub fn main()->i32{if N == -42i64{ret 42} ret 1}'
ok signed-lshift 'const N:i64:=comptime{21<<1} pub fn main()->i32{ret cast<i32>(N)}'
ok negated-parentheses 'const N:i64:=comptime{-(20+22)} pub fn main()->i32{if N == -42i64{ret 42} ret 1}'
ok double-negation 'const N:i64:=comptime{-(-42)} pub fn main()->i32{ret cast<i32>(N)}'
ok signed-division-chain 'const A:i64:=comptime{-420} const B:i64:=comptime{A/(-10)} pub fn main()->i32{ret cast<i32>(B)}'
ok signed-xor 'const N:i64:=comptime{40^2} pub fn main()->i32{ret cast<i32>(N)}'
ok signed-or 'const N:i64:=comptime{40|2} pub fn main()->i32{ret cast<i32>(N)}'
ok signed-and 'const N:i64:=comptime{63&42} pub fn main()->i32{ret cast<i32>(N)}'
ok signed-hex-min 'const N:i64:=comptime{-0x8000_0000_0000_0000} pub fn main()->i32{if N < 0i64{ret 42} ret 1}'
ok signed-binary 'const N:i64:=comptime{-0b101010} pub fn main()->i32{if N == -42i64{ret 42} ret 1}'
ok signed-from-layout 'struct S{a:u8,b:u64} const NEG:i64:=comptime{-offset_of<S>(b)} const SUM:i64:=comptime{NEG+50} pub fn main()->i32{ret cast<i32>(SUM)}'
ok unsigned-still-works 'const A:u64:=comptime{0xffffffffffffffff} pub fn main()->i32{if A == 0xffffffffffffffffu64{ret 42} ret 1}'
ok unsigned-layout-still-works 'struct S{a:u8,b:u64} pub fn main()->i32{ret cast<i32>(comptime{offset_of<S>(b)})+34}'
ok old-negative-runtime 'pub fn main()->i32{let a:i64 := -42i64; if a < 0i64 {ret 42} ret 1}'
no unsigned-negation 'const N:u64:=comptime{-42} pub fn main()->i32{ret 42}'
no unsigned-underflow 'const N:u64:=comptime{0-1} pub fn main()->i32{ret 42}'
no signed-positive-overflow 'const N:i64:=comptime{9223372036854775808} pub fn main()->i32{ret 42}'
no signed-min-magnitude-overflow 'const N:i64:=comptime{-9223372036854775809} pub fn main()->i32{ret 42}'
no signed-add-overflow 'const N:i64:=comptime{9223372036854775807+1} pub fn main()->i32{ret 42}'
no signed-sub-overflow 'const N:i64:=comptime{-9223372036854775808-1} pub fn main()->i32{ret 42}'
no signed-mul-overflow 'const N:i64:=comptime{9223372036854775807*2} pub fn main()->i32{ret 42}'
no signed-div-overflow 'const N:i64:=comptime{-9223372036854775808/-1} pub fn main()->i32{ret 42}'
no signed-div-zero 'const N:i64:=comptime{-42/0} pub fn main()->i32{ret 42}'
no signed-mod-zero 'const N:i64:=comptime{-42%0} pub fn main()->i32{ret 42}'
no signed-min-double-neg 'const N:i64:=comptime{-(-9223372036854775808)} pub fn main()->i32{ret 42}'
no signed-shift-overflow 'const N:i64:=comptime{1<<63} pub fn main()->i32{ret 42}'
no signed-shift-negative 'const N:i64:=comptime{-1<<2} pub fn main()->i32{ret 42}'
no signed-shift-count 'const N:i64:=comptime{42>>64} pub fn main()->i32{ret 42}'
no signed-i32-below-min 'const N:i32:=comptime{-2147483649} pub fn main()->i32{ret 42}'
no signed-i32-above-max 'const N:i32:=comptime{2147483648} pub fn main()->i32{ret 42}'
no signed-to-unsigned-negative 'const N:i64:=comptime{-42} const M:u64:=comptime{N} pub fn main()->i32{ret 42}'
no unsigned-huge-to-signed 'const N:u64:=comptime{18446744073709551615} const M:i64:=comptime{N} pub fn main()->i32{ret 42}'
no unsigned-standalone-negative 'pub fn main()->i32{ret cast<i32>(comptime{-1})}'
# Same bytes on deterministic typed HIR and compiled ELF from repeated native builds.
printf '%s\n' 'const A:i64:=comptime{-5000000000} const N:i64:=comptime{A+5000000042} pub fn main()->i32{ret cast<i32>(N)}' >"$w/input.kru"
./kru typed-hir "$w/input.kru" "$w/a.hir"
./kru typed-hir "$w/input.kru" "$w/b.hir"
cmp "$w/a.hir" "$w/b.hir"
./kru build "$w/input.kru" "$w/first.elf"
./kru build "$w/input.kru" "$w/second.elf"
cmp "$w/first.elf" "$w/second.elf"
echo "R58.13 PASS: $pass native executions, $reject negative/rejection tests, deterministic typed-HIR/ELF; host compiler tools blocked"
