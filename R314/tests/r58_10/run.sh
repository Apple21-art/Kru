#!/usr/bin/env bash
# R58.10 native compile-time type layout & bounded constexpr verification.
set -euo pipefail
cd "$(dirname "$0")/../.."
w=$(mktemp -d "${TMPDIR:-/tmp}/kru-r5810.XXXXXXXX")
trap 'rm -rf -- "$w"' EXIT
mkdir "$w/blocked"
for t in cc gcc clang as ld nasm make python python3; do
  printf '#!/bin/sh\nexit 97\n' > "$w/blocked/$t"
  chmod +x "$w/blocked/$t"
done
export PATH="$w/blocked:$PATH"
passed=0; rejected=0
status() { local rc=0; "$@" >/dev/null 2>"$w/stderr" || rc=$?; printf '%s' "$rc"; }
ok() {
  local label=$1 src=$2 want=${3:-42}
  printf '%s\n' "$src" > "$w/input.kru"
  ./kru build "$w/input.kru" "$w/out.elf" >"$w/stdout" 2>"$w/stderr" || { echo "FAILED compile: $label" >&2; cat "$w/stderr" >&2; exit 1; }
  local got; got=$(status "$w/out.elf")
  [[ $got -eq $want ]] || { echo "FAILED execution: $label ($got expected $want)" >&2; exit 1; }
  passed=$((passed+1))
}
no() {
  local label=$1 src=$2
  printf '%s\n' "$src" > "$w/input.kru"
  printf 'PRESERVE EXISTING OUTPUT' > "$w/out.elf"
  if ./kru build "$w/input.kru" "$w/out.elf" >"$w/stdout" 2>"$w/stderr"; then echo "FAILED to reject: $label" >&2; exit 1; fi
  [[ $(cat "$w/out.elf") == 'PRESERVE EXISTING OUTPUT' ]] || { echo "FAILED output preservation: $label" >&2; exit 1; }
  rejected=$((rejected+1))
}
ok scalar-i64 'pub fn main()->i32{ret cast<i32>(comptime { size_of<i64>() })+34}'
ok scalar-u32 'pub fn main()->i32{ret cast<i32>(comptime { size_of<u32>() })+38}'
ok scalar-isize 'pub fn main()->i32{ret cast<i32>(comptime { size_of<isize>() })+34}'
ok scalar-usize 'pub fn main()->i32{ret cast<i32>(comptime { align_of<usize>() })+34}'
ok scalar-i8 'pub fn main()->i32{ret cast<i32>(comptime { size_of<i8>() })+41}'
ok scalar-u8 'pub fn main()->i32{ret cast<i32>(comptime { align_of<u8>() })+41}'
ok scalar-i16 'pub fn main()->i32{ret cast<i32>(comptime { size_of<i16>() })+40}'
ok scalar-u16 'pub fn main()->i32{ret cast<i32>(comptime { align_of<u16>() })+40}'
ok scalar-i128 'pub fn main()->i32{ret cast<i32>(comptime { size_of<i128>() })+26}'
ok scalar-u128 'pub fn main()->i32{ret cast<i32>(comptime { align_of<u128>() })+26}'
ok scalar-f32 'pub fn main()->i32{ret cast<i32>(comptime { size_of<f32>() })+38}'
ok scalar-f64 'pub fn main()->i32{ret cast<i32>(comptime { align_of<f64>() })+34}'
ok scalar-f16 'pub fn main()->i32{ret cast<i32>(comptime { size_of<f16>() })+40}'
ok scalar-bf16 'pub fn main()->i32{ret cast<i32>(comptime { align_of<bf16>() })+40}'
ok scalar-f128 'pub fn main()->i32{ret cast<i32>(comptime { size_of<f128>() })+26}'
ok scalar-fp8-a 'pub fn main()->i32{ret cast<i32>(comptime { size_of<f8e4m3fn>() })+41}'
ok scalar-fp8-b 'pub fn main()->i32{ret cast<i32>(comptime { align_of<f8e5m2>() })+41}'
ok scalar-bool 'pub fn main()->i32{ret cast<i32>(comptime { size_of<bool>() })+41}'
ok scalar-char 'pub fn main()->i32{ret cast<i32>(comptime { align_of<char>() })+38}'
ok array-u64 'pub fn main()->i32{ret cast<i32>(comptime { size_of<[i64; 5]>() })+2}'
ok nested-array 'pub fn main()->i32{ret cast<i32>(comptime { size_of<[[u16; 7]; 3]>() })}'
ok array-align 'pub fn main()->i32{ret cast<i32>(comptime { align_of<[[u16; 7]; 3]>() })+40}'
ok zero-array 'pub fn main()->i32{ret cast<i32>(comptime { size_of<[u8; 0]>() })+42}'
ok array-expr 'pub fn main()->i32{ret cast<i32>(comptime { size_of<[u64; 2+3]>() + 6/3 })}'
ok nested-size-expr 'pub fn main()->i32{ret cast<i32>(comptime { size_of<[u8; size_of<[[u16; 3]; 7]>()]>() })}'
ok math-precedence 'pub fn main()->i32{ret cast<i32>(comptime { 2 + 4 * 10 })}'
ok math-parentheses 'pub fn main()->i32{ret cast<i32>(comptime { (3+4)*6 })}'
ok math-division 'pub fn main()->i32{ret cast<i32>(comptime { 210 / 5 })}'
ok math-remainder 'pub fn main()->i32{ret cast<i32>(comptime { 88 % 46 })}'
ok math-shift 'pub fn main()->i32{ret cast<i32>(comptime { (1 << 5) | 10 })}'
ok math-shift-right 'pub fn main()->i32{ret cast<i32>(comptime { (90 >> 1) - 3 })}'
ok math-and 'pub fn main()->i32{ret cast<i32>(comptime { 255 & 42 })}'
ok math-xor 'pub fn main()->i32{ret cast<i32>(comptime { (255 & 42) ^ 0 })}'
ok hex-in-array 'pub fn main()->i32{ret cast<i32>(comptime { size_of<[i8; 0x2A]>() })}'
ok binary-expr 'pub fn main()->i32{ret cast<i32>(comptime { (0b11 << 3) + 0o22 })}'
ok inferred-local 'pub fn main()->i32{let x:=comptime{size_of<[f64;6]>()};ret cast<i32>(x)-6}'
ok big-array 'pub fn main()->i32{let x:=comptime{size_of<[u8;4294967296]>()};if x==4294967296u64{ret 42}ret 1}'
ok highbit 'pub fn main()->i32{let x:=comptime{1 << 63};if x==9223372036854775808u64{ret 42}ret 1}'
no reject-zero-division 'pub fn main()->i32{ret cast<i32>(comptime {42/0})}'
no reject-zero-modulo 'pub fn main()->i32{ret cast<i32>(comptime {42%0})}'
no reject-sub-underflow 'pub fn main()->i32{ret cast<i32>(comptime {4-5})}'
no reject-add-overflow 'pub fn main()->i32{ret cast<i32>(comptime {18446744073709551615+1})}'
no reject-mul-overflow 'pub fn main()->i32{ret cast<i32>(comptime {18446744073709551615*2})}'
no reject-shift-64 'pub fn main()->i32{ret cast<i32>(comptime {1<<64})}'
no reject-shift-overflow 'pub fn main()->i32{ret cast<i32>(comptime {3<<63})}'
no reject-rshift-64 'pub fn main()->i32{ret cast<i32>(comptime {128>>64})}'
no reject-array-overflow 'pub fn main()->i32{ret cast<i32>(comptime {size_of<[u64;18446744073709551615]>()})}'
no reject-array-literal-overflow 'pub fn main()->i32{ret cast<i32>(comptime {size_of<[u8;18446744073709551616]>()})}'
no reject-array-zero-div 'pub fn main()->i32{ret cast<i32>(comptime {size_of<[i32;1/0]>()})}'
no reject-array-negative 'pub fn main()->i32{ret cast<i32>(comptime {size_of<[u8;0-1]>()})}'
no reject-unsized-str 'pub fn main()->i32{ret cast<i32>(comptime {size_of<str>()})}'
no reject-unsized-BigInt 'pub fn main()->i32{ret cast<i32>(comptime {size_of<BigInt>()})}'
no reject-user-type 'pub fn main()->i32{ret cast<i32>(comptime {size_of<Custom>()})}'
no reject-ref-type 'pub fn main()->i32{ret cast<i32>(comptime {size_of<ref i32>()})}'
no reject-io-call 'pub fn main()->i32{ret cast<i32>(comptime {argc()})}'
no reject-variable-ref 'pub fn main()->i32{let x:=5;ret cast<i32>(comptime {x+37})}'
no reject-not-comptime 'pub fn main()->i32{ret cast<i32>(size_of<i64>())}'
no reject-unknown-intrinsic 'pub fn main()->i32{ret cast<i32>(comptime {offset_of<i64>()})}'
no reject-non-scalar-reflection 'pub fn main()->i32{ret cast<i32>(comptime {align_of<[str;5]>()})}'
no reject-negative-unary 'pub fn main()->i32{ret cast<i32>(comptime {-1})}'
# More than 16 nested type descriptors must be rejected without recursion corruption.
arraytype='u8'
for ((i=0;i<17;i++)); do arraytype="[$arraytype;1]";done
no reject-too-deep "pub fn main()->i32{ret cast<i32>(comptime {size_of<$arraytype>()})}"
# Deterministic output and HIR: comptime arithmetic folds to a single 32-bit CONST.
printf 'pub fn main()->i32{ret cast<i32>(comptime {(1<<5)+10})}\n' > "$w/input.kru"
./kru build "$w/input.kru" "$w/a.elf"
./kru build "$w/input.kru" "$w/b.elf"
cmp "$w/a.elf" "$w/b.elf"
./kru typed-hir "$w/input.kru" "$w/a.khir"
./kru typed-hir "$w/input.kru" "$w/b.khir"
cmp "$w/a.khir" "$w/b.khir"
# Compare source-stage HIR density: full constant evaluation avoids runtime ALU IR.
printf 'pub fn main()->i32{ret cast<i32>((1u64<<5u64)+10u64)}\n' > "$w/runtime.kru"
./kru typed-hir "$w/runtime.kru" "$w/runtime.khir"
nfold=$(od -An -tu4 -j 12 -N4 "$w/a.khir" | tr -d '[:space:]')
nruntime=$(od -An -tu4 -j 12 -N4 "$w/runtime.khir" | tr -d '[:space:]')
[[ $nfold -eq 12 && $nruntime -eq 16 ]] || { echo "Unexpected HIR count: comptime=$nfold runtime=$nruntime" >&2; exit 1; }
echo "R58.10 PASS: $passed native executions, $rejected compile-time rejections, deterministic ELF/HIR, host tools blocked"
