#!/usr/bin/env bash
# R58.1 native mixed scalar/checked-cast regression. Compilation must never call host tools.
set -euo pipefail
cd "$(dirname "$0")/../.."
scratch=$(mktemp -d "${TMPDIR:-/tmp}/kru-r581-test.XXXXXXXX")
trap 'rm -rf -- "$scratch"' EXIT
mkdir "$scratch/blocked"
for tool in python python3 gcc cc clang as ld make nasm;do
  printf '#!/bin/sh\necho "HOST TOOL INVOKED" >&2\nexit 97\n' > "$scratch/blocked/$tool"
  chmod +x "$scratch/blocked/$tool"
done
export PATH="$scratch/blocked:$PATH"
passed=0
check() {
  local label=$1 wanted=$2 source=$3 result=0
  printf '%s\n' "$source" > "$scratch/test.kru"
  ./kru build "$scratch/test.kru" "$scratch/result.elf" > "$scratch/out" 2> "$scratch/err" || { cat "$scratch/err" >&2;echo "FAIL compile $label" >&2;exit 1; }
  "$scratch/result.elf" > "$scratch/out" 2> "$scratch/err" || result=$?
  if [[ "$result" != "$wanted" ]]; then echo "FAIL $label: $result != $wanted" >&2;cat "$scratch/err" >&2;exit 1;fi
  ((passed+=1))
}
reject() {
  local label=$1 source=$2
  printf 'ORIGINAL\n' > "$scratch/result.elf"
  printf '%s\n' "$source" > "$scratch/test.kru"
  if ./kru build "$scratch/test.kru" "$scratch/result.elf" > "$scratch/out" 2> "$scratch/err";then echo "FAIL accepted $label" >&2;exit 1;fi
  [[ $(cat "$scratch/result.elf") == ORIGINAL ]] || { echo "FAIL non-atomic rejection $label" >&2;exit 1; }
  ((passed+=1))
}
check i32-regression 42 'pub fn main()->i32{var x:=40; x+=2;ret x}'
check i64-regression 42 'pub fn main()->i64{ret 7000000000 / 1000000000 + 35}'
check u64-regression 42 'pub fn main()->u64{ret 18446744073709551615 / 3 - 6148914691236517163}'
check mixed-signature 42 'fn f(a:i64,b:i32,c:u64)->i64{let x:i32:=b+2;let y:u64:=c+3;ret a+4000000000} pub fn main()->i32{let z:i64:=f(4000000000,10,42);if z==8000000000{ret 42}ret 1}'
check inferred-cross-return 42 'fn wide()->u64{ret 18446744073709551615}pub fn main()->i32{let x:=wide();if x==18446744073709551615{ret 42}ret 1}'
check nested-cross-args 42 'fn f(x:i32,y:u64)->i64{ret 5000000000}fn g(x:i64)->i32{ret 42}pub fn main()->i32{ret g(f(2,18446744073709551615))}'
check mixed-logic 42 'pub fn main()->i32{let x:i64:=-9000000000;let y:u64:=18446744073709551615;if x < -2 && y > 9223372036854775807{ret 42}ret 1}'
check mutable-cross-local 42 'pub fn main()->i32{var x:i32:=1;var y:i64:=3000000000;var z:u64:=18446744073709551615;x+=41;y+=5000000000;z>>=63;if y==8000000000 && z==1{ret x}ret 1}'
check recursive-mixed 42 'fn iter(x:i32,y:i64)->i64{if x==0{ret y}ret iter(x-1,y+1)}pub fn main()->i32{let y:i64:=iter(4,8000000000);if y==8000000004{ret 42}ret 1}'
check argc-preserved 42 'pub fn main()->i32{if argc()>=1 {ret 42}ret 3}'
check cast-signextend 42 'pub fn main()->i32{let x:i32:=-2147483648;let y:i64:=cast<i64>(x);if y==-2147483648{ret 42}ret 1}'
check cast-to-i32-boundary 42 'pub fn main()->i32{let x:i64:=-2147483648;let y:i32:=cast<i32>(x);if y<0{ret 42}ret 1}'
check cast-u64-to-i64 42 'pub fn main()->i32{let x:u64:=9223372036854775807;let y:i64:=cast<i64>(x);if y==9223372036854775807{ret 42}ret 1}'
check cast-u64-to-i32 42 'pub fn main()->i32{let x:u64:=2147483647;let y:i32:=cast<i32>(x);if y==2147483647{ret 42}ret 1}'
check cast-i32-to-u64 42 'pub fn main()->i32{let x:i32:=2147483647;let y:u64:=cast<u64>(x);if y==2147483647{ret 42}ret 1}'
check cast-i64-to-u64 42 'pub fn main()->i32{let x:i64:=9223372036854775807;let y:u64:=cast<u64>(x);if y==9223372036854775807{ret 42}ret 1}'
check cast-literal-context 42 'pub fn main()->i32{if cast<u64>(18446744073709551615)>2{ret 42}ret 1}'
check cast-chain 42 'pub fn main()->i32{let x:i32:=-1;let y:i64:=cast<i64>(x);ret cast<i32>(y)+43}'
check cast-trap-i64-low 101 'pub fn main()->i32{let x:i64:=-2147483649;ret cast<i32>(x)}'
check cast-trap-i64-high 101 'pub fn main()->i32{let x:i64:=2147483648;ret cast<i32>(x)}'
check cast-trap-u64-i32 101 'pub fn main()->i32{let x:u64:=2147483648;ret cast<i32>(x)}'
check cast-trap-u64-i64 101 'pub fn main()->i32{let x:u64:=9223372036854775808;let y:i64:=cast<i64>(x);ret 42}'
check cast-trap-i32-u64 101 'pub fn main()->i32{let x:i32:=-1;let y:u64:=cast<u64>(x);ret 42}'
check cast-trap-i64-u64 101 'pub fn main()->i32{let x:i64:=-1;let y:u64:=cast<u64>(x);ret 42}'
check cast-trap-maxu64-i32 101 'pub fn main()->i32{let x:u64:=18446744073709551615;ret cast<i32>(x)}'
reject untyped-cross-add 'pub fn main()->i32{let x:i32:=1;let y:i64:=4000000000;ret x+y}'
reject return-mismatch 'fn f()->i64{ret 4000000000}pub fn main()->i32{ret f()}'
reject declaration-mismatch 'fn f()->i64{ret 5000000000}pub fn main()->i32{let x:i32:=f();ret 42}'
reject assignment-mismatch 'fn f()->i64{ret 5000000000}pub fn main()->i32{var x:i32:=1;x=f();ret x}'
reject call-arg-mismatch 'fn f(x:i32)->i32{ret x}fn g()->i64{ret 3000000000}pub fn main()->i32{ret f(g())}'
reject equality-type-mismatch 'fn g()->u64{ret 44}pub fn main()->i32{let x:i32:=42;if x==g(){ret 2}ret 42}'
reject cast-constant-negative-u64 'pub fn main()->u64{ret cast<u64>(-1)}'
reject cast-constant-overflow-i32 'pub fn main()->i32{ret cast<i32>(2147483648)}'
# Ensure same source compiles byte-for-byte deterministically via actual CLI.
printf '%s\n' 'fn f(x:i32,y:i64)->i64{ret y + cast<i64>(x)} pub fn main()->i32{let v:i64:=f(2,40);ret cast<i32>(v)}' > "$scratch/test.kru"
./kru build "$scratch/test.kru" "$scratch/one.elf"
./kru build "$scratch/test.kru" "$scratch/two.elf"
cmp "$scratch/one.elf" "$scratch/two.elf"
"$scratch/two.elf" || rc=$?
[[ ${rc:-0} == 42 ]] || { echo 'FAIL mixed-mode deterministic executable' >&2;exit 1; }
echo "R58.1 PASS: $passed compiled/trap/rejection checks plus deterministic native ELF; compiler/toolchain/Python blocked"
