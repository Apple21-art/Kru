#!/usr/bin/env bash
# Kru R58.14: native assert/assert_equal/panic statement semantics.
set -euo pipefail
cd "$(dirname "$0")/../.."
w=$(mktemp -d "${TMPDIR:-/tmp}/kru-r5814.XXXXXXXX")
trap 'rm -rf -- "$w"' EXIT
mkdir "$w/blocked"
for cmd in cc gcc clang as ld nasm make python python3; do
  printf '#!/bin/sh\nexit 97\n' > "$w/blocked/$cmd"
  chmod +x "$w/blocked/$cmd"
done
export PATH="$w/blocked:$PATH"
pass=0; traps=0; rejects=0
run() {
  local label=$1 code=$2 expected=$3 got=0
  printf '%s\n' "$code" > "$w/program.kru"
  if ! ./kru build "$w/program.kru" "$w/program.elf" > "$w/compiler.out" 2> "$w/compiler.err"; then
    printf 'R58.14 FAIL compile %s: %s\n' "$label" "$(cat "$w/compiler.err")" >&2;exit 1
  fi
  "$w/program.elf" > "$w/stdout" 2> "$w/stderr" || got=$?
  if [[ $got != "$expected" ]]; then
    printf 'R58.14 FAIL run %s: got %s expected %s\n' "$label" "$got" "$expected" >&2;exit 1
  fi
  if [[ $expected == 101 ]]; then traps=$((traps+1)); else pass=$((pass+1)); fi
}
reject() {
  local label=$1 code=$2
  printf '%s\n' "$code" > "$w/program.kru"
  printf 'EXISTING-ELF' > "$w/program.elf"
  if ./kru build "$w/program.kru" "$w/program.elf" > "$w/compiler.out" 2> "$w/compiler.err"; then
    printf 'R58.14 FAIL reject %s: accepted invalid source\n' "$label" >&2;exit 1
  fi
  [[ $(cat "$w/program.elf") == EXISTING-ELF ]] || { echo "R58.14 FAIL fail-atomic $label" >&2; exit 1; }
  rejects=$((rejects+1))
}
run true 'pub fn main()->i32 { assert(1);ret 42 }' 42
run truthiness 'pub fn main()->i32 {assert(99);ret 42}' 42
run basic-equal 'pub fn main()->i32 {assert_equal(21+21,42);ret 42}' 42
run equal-u64 'pub fn main()->i32 {assert_equal(18446744073709551615u64,0xffffffffffffffffu64);ret 42}' 42
run equal-i64 'pub fn main()->i32 {assert_equal(-5000000000i64,-5000000000i64);ret 42}' 42
run variable 'pub fn main()->i32 {var x:=2;x*=21;assert_equal(x,42);ret x}' 42
run loop 'pub fn main()->i32 {var x:=0;while x<42{ x+=1;assert(x<43) }assert_equal(x,42);ret x}' 42
run nested 'pub fn main()->i32 {if 1 { assert(1); assert_equal(21*2,42) } else { panic() } ret 42}' 42
run function 'fn is_positive(x:i64)->i32 {if x>0i64{ret 1}ret 0} pub fn main()->i32 {assert(is_positive(42i64));ret 42}' 42
run cast 'pub fn main()->i32 {let big:=5000000042i64;assert_equal(cast<i32>(big - 5000000000i64),42);ret 42}' 42
run short-circuit 'pub fn main()->i32 {assert(1|| (1/0)); assert(0 || 1);ret 42}' 42
run u32 'pub fn main()->i32 {var x:=0xffffffffu32;x+=1u32;assert_equal(x,0u32);ret 42}' 42
run plain-false 'pub fn main()->i32 {assert(0);ret 42}' 101
run neg-truth 'pub fn main()->i32 {assert(0i64);ret 42}' 101
run equal-false 'pub fn main()->i32 {assert_equal(41,42);ret 42}' 101
run unsigned-false 'pub fn main()->i32 {assert_equal(1u64,2u64);ret 42}' 101
run panic-terminal 'pub fn main()->i32 {panic()}' 101
run panic-in-branch 'pub fn main()->i32 {if 1 {panic()} ret 42}' 101
run assert-in-loop 'pub fn main()->i32 {var x:=0;while x<3{x+=1;assert(x<3)}ret 42}' 101
run passing-branch 'pub fn main()->i32 {if 0 {panic()} else {assert_equal(42,42)}ret 42}' 42
reject mismatch 'pub fn main()->i32 {assert_equal(1i64,1u64);ret 42}'
reject mismatch-wide 'pub fn main()->i32 {assert_equal(1i64,1i32);ret 42}'
reject no-arguments 'pub fn main()->i32 {assert();ret 42}'
reject too-many 'pub fn main()->i32 {assert(1,2);ret 42}'
reject equal-one 'pub fn main()->i32 {assert_equal(1);ret 42}'
reject equal-three 'pub fn main()->i32 {assert_equal(1,1,1);ret 42}'
reject panic-arguments 'pub fn main()->i32 {panic(42);ret 42}'
reject misspelled 'pub fn main()->i32 {assert_equals(42,42);ret 42}'
reject missing-close 'pub fn main()->i32 {assert(1;ret 42}'
reject unrelated-types 'pub fn main()->i32 {assert_equal(42u32,42);ret 42}'
# Deterministic typed-HIR and ELF builds.
printf '%s\n' 'pub fn main()->i32 {let x:=21*2;assert_equal(x,42);ret x}' > "$w/repeat.kru"
./kru typed-hir "$w/repeat.kru" "$w/a.hir"
./kru typed-hir "$w/repeat.kru" "$w/b.hir"
cmp "$w/a.hir" "$w/b.hir"
./kru build "$w/repeat.kru" "$w/a.elf"
./kru build "$w/repeat.kru" "$w/b.elf"
cmp "$w/a.elf" "$w/b.elf"
printf 'R58.14 PASS: %s native success, %s expected traps, %s rejects, deterministic typed HIR/ELF, host tools blocked\n' "$pass" "$traps" "$rejects"
