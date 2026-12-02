#!/usr/bin/env bash
# R58.2 Codex integer-literal typing/promotion regression through native CLI.
set -euo pipefail
cd "$(dirname "$0")/../.."
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r582.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
mkdir "$work/no-host-tools"
for tool in cc gcc clang as ld nasm make python python3; do
  printf '#!/bin/sh\necho "FORBIDDEN host tool: %s" >&2\nexit 97\n' "$tool" > "$work/no-host-tools/$tool"
  chmod +x "$work/no-host-tools/$tool"
done
export PATH="$work/no-host-tools:$PATH"
npass=0
nreject=0
check(){
  local label=$1 want=$2 src=$3 rc=0
  printf '%s\n' "$src" > "$work/test.kru"
  ./kru build "$work/test.kru" "$work/test.elf" >"$work/out" 2>"$work/err" || { echo "FAILED compile: $label" >&2; cat "$work/err" >&2; exit 1; }
  "$work/test.elf" >"$work/out" 2>"$work/err" || rc=$?
  [[ $rc -eq $want ]] || { echo "FAILED run: $label (got $rc expected $want)" >&2; exit 1; }
  ((npass+=1))
}
reject(){
  local label=$1 src=$2
  printf 'ORIGINAL\n' > "$work/test.elf"
  printf '%s\n' "$src" > "$work/test.kru"
  if ./kru build "$work/test.kru" "$work/test.elf" >"$work/out" 2>"$work/err"; then
    echo "FAILED reject: $label" >&2; exit 1
  fi
  [[ $(cat "$work/test.elf") == ORIGINAL ]] || { echo "FAILED atomic output: $label" >&2; exit 1; }
  ((nreject+=1))
}
check i32-suffix 42 'pub fn main()->i32{ret 42i32}'
check i32-suffix-inferred 42 'pub fn main()->i32{let a:=42i32;ret a}'
check i64-suffix-inferred 42 'pub fn main()->i32{let a:=5000000000i64;if a==5000000000i64{ret 42}ret 1}'
check u64-suffix-inferred 42 'pub fn main()->i32{let a:=18446744073709551615u64;if a>9223372036854775807u64{ret 42}ret 1}'
check implicit-pos-promotion 42 'pub fn main()->i32{let a:=5000000000;if a==5000000000i64{ret 42}ret 1}'
check implicit-neg-promotion 42 'pub fn main()->i32{let a:=-5000000000;if a==-5000000000i64{ret 42}ret 1}'
check pos-i64-max 42 'pub fn main()->i32{let a:=9223372036854775807i64;if a>0i64{ret 42}ret 1}'
check neg-i64-min 42 'pub fn main()->i32{let a:=-9223372036854775808i64;if a<0i64{ret 42}ret 1}'
check implicit-i64-max 42 'pub fn main()->i32{let a:=9223372036854775807;if a>0i64{ret 42}ret 1}'
check implicit-i64-min 42 'pub fn main()->i32{let a:=-9223372036854775808;if a<0i64{ret 42}ret 1}'
check i32-upper-bound 42 'pub fn main()->i32{if 2147483647i32>0i32{ret 42}ret 1}'
check i32-lower-bound 42 'pub fn main()->i32{if -2147483648i32<0i32{ret 42}ret 1}'
check u64-upper-hex 42 'pub fn main()->i32{let x:=0xFFFF_FFFF_FFFF_FFFFu64;if x==18446744073709551615u64{ret 42}ret 1}'
check u64-octal 42 'pub fn main()->i32{let x:=0o52u64;if x==42u64{ret 42}ret 1}'
check i64-binary 42 'pub fn main()->i32{let x:=0b101010i64;if x==42i64{ret 42}ret 1}'
check i64-hex 42 'pub fn main()->i32{let x:=0x2Ai64;if x==42i64{ret 42}ret 1}'
check i32-binary 42 'pub fn main()->i32{ret 0b101_010i32}'
check inferred-add-literal 42 'pub fn main()->i32{let x:=5000000000+42;if x==5000000042i64{ret 42}ret 1}'
check inferred-minus-literal 42 'pub fn main()->i32{let x:=-5000000000+42;if x==-4999999958i64{ret 42}ret 1}'
check inferred-large-mul 42 'pub fn main()->i32{let x:=5000000000*2;if x==10000000000i64{ret 42}ret 1}'
check i64-passing-suffix 42 'fn f(x:i64)->i32{if x==5000000000i64{ret 42}ret 1} pub fn main()->i32{ret f(5000000000i64)}'
check i64-passing-context 42 'fn f(x:i64)->i32{if x==5000000000i64{ret 42}ret 1} pub fn main()->i32{ret f(5000000000)}'
check u64-passing-suffix 42 'fn f(x:u64)->i32{if x==18446744073709551615u64{ret 42}ret 1} pub fn main()->i32{ret f(18446744073709551615u64)}'
check signed-hex-min 42 'pub fn main()->i32{let x:=-0x8000000000000000i64;if x<0i64{ret 42}ret 1}'
check cast-wide-explicit 42 'pub fn main()->i32{let x:=2147483647u64;ret cast<i32>(x)-2147483605}'
check cast-narrow-inrange 42 'pub fn main()->i32{let x:=42i64;ret cast<i32>(x)}'
check cast-checked-trap 101 'pub fn main()->i32{let x:=2147483648i64;ret cast<i32>(x)}'
check cast-checked-trap-unused 101 'pub fn main()->i32{let x:=2147483648i64;let y:=cast<i32>(x);ret 42}'
check unsigned-shift 42 'pub fn main()->i32{let x:=9223372036854775808u64;if (x>>63u64)==1u64{ret 42}ret 1}'
check unsigned-shift-trap 101 'pub fn main()->i32{let x:=1u64;let y:=64u64;ret cast<i32>(x<<y)}'
check mixed-sig 42 'fn f(a:i64,b:u64,c:i32)->i32{if a==4000000000i64 && b==3u64{ret c}ret 1}pub fn main()->i32{ret f(4000000000i64,3u64,42i32)}'
check mixed-locals-mut 42 'pub fn main()->i32{var x:=4000000000i64;var y:=2u64;x+=2i64;y+=1u64;if x==4000000002i64 && y==3u64{ret 42}ret 1}'
check loop-suffix 42 'pub fn main()->i32{var x:=40i64;while x<42i64{x+=1i64}ret cast<i32>(x)}'
check no-suffix-original 42 'pub fn main()->i32{let x:=40;ret x+2}'
check original-i64-context 42 'pub fn main()->i64{ret 7000000000/1000000000+35}'
check original-u64-context 42 'pub fn main()->u64{ret 18446744073709551615/3-6148914691236517163}'
check negative-explicit-i64 42 'pub fn main()->i32{let x:i64:=-5000000000;if x<0{ret 42}ret 1}'
reject untyped-return-overflow 'pub fn main()->i32{ret 5000000000}'
reject explicit-i32-overflow 'pub fn main()->i32{let x:i32:=5000000000;ret 42}'
reject explicit-i32-suffix-mismatch 'pub fn main()->i32{let x:i32:=42i64;ret 42}'
reject i32-negative-overflow 'pub fn main()->i32{let x:=-2147483649i32;ret 42}'
reject i32-positive-overflow 'pub fn main()->i32{let x:=2147483648i32;ret 42}'
reject i64-negative-overflow 'pub fn main()->i32{let x:=-9223372036854775809i64;ret 42}'
reject i64-positive-overflow 'pub fn main()->i32{let x:=9223372036854775808i64;ret 42}'
reject u64-positive-overflow 'pub fn main()->i32{let x:=18446744073709551616u64;ret 42}'
reject unsigned-negative 'pub fn main()->i32{let x:=-1u64;ret 42}'
reject unsigned-negative-zero 'pub fn main()->i32{let x:=-0u64;ret 42}'
reject unknown-u16 'pub fn main()->i32{let x:=42u16;ret 42}'
reject unknown-i128 'pub fn main()->i32{let x:=42i128;ret 42}'
reject unknown-f32 'pub fn main()->i32{let x:=42f32;ret 42}'
reject incorrect-case 'pub fn main()->i32{let x:=42I64;ret 42}'
reject malformed-suffix 'pub fn main()->i32{let x:=42i64bad;ret 42}'
reject unknown-suffix-hex 'pub fn main()->i32{let x:=0xffabcdu64q;ret 42}'
reject inferred-i128-unsupported 'pub fn main()->i32{let x:=9223372036854775808;ret 42}'
reject inferred-negative-i128 'pub fn main()->i32{let x:=-9223372036854775809;ret 42}'
reject cast-constant-too-large 'pub fn main()->i32{ret cast<i32>(2147483648)}'
reject cast-constant-typed-invalid 'pub fn main()->i32{ret cast<i32>(2147483648i32)}'
reject wrong-arg-type 'fn f(a:i64)->i32{ret 42}pub fn main()->i32{ret f(42i32)}'
reject wrong-return-type 'pub fn main()->i32{ret 42i64}'
reject wrong-u64-mix 'pub fn main()->i32{let a:=42u64;let b:=1i64;if a+b{ret 42}ret 1}'
reject invalid-separator 'pub fn main()->i32{let a:=42_i64;ret 42}'
reject double-underscore 'pub fn main()->i32{let a:=1__0i64;ret 42}'
reject leading-underscore 'pub fn main()->i32{let a:=0x_FFu64;ret 42}'
# Codegen determinism must include a large inferred value and an explicit u64 suffix.
printf '%s\n' 'pub fn main()->i32{let x:=5000000000;let y:=0xFFFFFFFFFFFFFFFFu64;if x==5000000000i64 && y>9223372036854775807u64{ret 42}ret 1}' > "$work/test.kru"
./kru build "$work/test.kru" "$work/deterministic-a.elf"
./kru build "$work/test.kru" "$work/deterministic-b.elf"
cmp "$work/deterministic-a.elf" "$work/deterministic-b.elf"
rc=0; "$work/deterministic-b.elf" || rc=$?
[[ $rc -eq 42 ]] || { echo "FAILED deterministic runtime: $rc" >&2; exit 1; }
echo "R58.2 PASS: $npass native executions/traps, $nreject rejection and atomic-output checks, reproducible ELF; host tools blocked"
