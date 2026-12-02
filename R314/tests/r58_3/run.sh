#!/usr/bin/env bash
# R58.3 native u32 + checked-panic preservation. Host compiler, assembler,
# linker and Python are intentionally blocked in the normal Kru build path.
set -euo pipefail
cd "$(dirname "$0")/../.."
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r583.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
mkdir "$work/blocked"
for tool in cc gcc clang as ld nasm make python python3; do
  printf '#!/bin/sh\necho "FORBIDDEN host tool: %s" >&2\nexit 97\n' "$tool" > "$work/blocked/$tool"
  chmod +x "$work/blocked/$tool"
done
export PATH="$work/blocked:$PATH"
pass=0; rejected=0
run(){
  local label=$1 wanted=$2 src=$3 rc=0
  printf '%s\n' "$src" > "$work/case.kru"
  ./kru build "$work/case.kru" "$work/case.elf" > "$work/out" 2> "$work/err" || { echo "R58.3 failed to compile $label" >&2;cat "$work/err" >&2;exit 1; }
  "$work/case.elf" > "$work/out" 2> "$work/err" || rc=$?
  if [[ $rc != "$wanted" ]]; then echo "R58.3 wrong result for $label ($rc, expected $wanted)" >&2; cat "$work/err" >&2;exit 1;fi
  ((pass+=1))
}
reject(){
  local label=$1 src=$2
  printf 'ORIGINAL\n' > "$work/case.elf"
  printf '%s\n' "$src" > "$work/case.kru"
  if ./kru build "$work/case.kru" "$work/case.elf" > "$work/out" 2> "$work/err";then echo "R58.3 incorrectly accepted $label" >&2;exit 1;fi
  [[ $(cat "$work/case.elf") == ORIGINAL ]] || { echo "R58.3 clobbered output on $label" >&2;exit 1; }
  ((rejected+=1))
}
run u32-main 42 'pub fn main()->u32{ret 42u32}'
run u32-wrapping-add 42 'pub fn main()->i32{let x:=4294967295u32;if x+1u32==0u32{ret 42}ret 1}'
run u32-wrapping-sub 42 'pub fn main()->i32{let x:=0u32;if x-1u32==4294967295u32{ret 42}ret 1}'
run u32-wrapping-mul 42 'pub fn main()->i32{let x:=2147483648u32;if x*2u32==0u32{ret 42}ret 1}'
run u32-unsigned-less 42 'pub fn main()->i32{let x:=4294967295u32; if x>2147483648u32{ret 42}ret 1}'
run u32-div 42 'pub fn main()->i32{let x:=4294967295u32;if x/65535u32==65537u32{ret 42}ret 1}'
run u32-mod 42 'pub fn main()->i32{let x:=4294967295u32;if x%100u32==95u32{ret 42}ret 1}'
run u32-lsr 42 'pub fn main()->i32{let x:=4294967295u32;let c:=31u32;if x>>c==1u32{ret 42}ret 1}'
run u32-lsl 42 'pub fn main()->i32{let x:=1u32;if x<<31u32==2147483648u32{ret 42}ret 1}'
run u32-bitnot 42 'pub fn main()->i32{let x:=0u32;if ~x==4294967295u32{ret 42}ret 1}'
run cast-u32-i64 42 'pub fn main()->i32{let x:=4294967295u32;if cast<i64>(x)==4294967295i64{ret 42}ret 1}'
run cast-u32-u64 42 'pub fn main()->i32{let x:=4294967295u32;if cast<u64>(x)==4294967295u64{ret 42}ret 1}'
run cast-u32-i32 42 'pub fn main()->i32{let x:=2147483647u32;ret cast<i32>(x)-2147483605}'
run cast-i32-u32 42 'pub fn main()->i32{let x:=42i32;if cast<u32>(x)==42u32{ret 42}ret 1}'
run cast-i64-u32 42 'pub fn main()->i32{let x:=4294967295i64;if cast<u32>(x)==4294967295u32{ret 42}ret 1}'
run cast-u64-u32 42 'pub fn main()->i32{let x:=4294967295u64;if cast<u32>(x)==4294967295u32{ret 42}ret 1}'
run mixed-abi 42 'fn f(x:u32,y:i64,z:u64)->u32{if y==4i64 && z==7u64{ret x+1u32}ret 0u32}pub fn main()->i32{ret cast<i32>(f(41u32,4i64,7u64))}'
run recursive-u32 42 'fn f(x:u32)->u32{if x==1u32{ret x}ret f(x-1u32)}pub fn main()->i32{ret cast<i32>(f(2u32))+41}'
run u32-mut 42 'pub fn main()->i32{var a:u32:=4294967295u32;a+=43u32;ret cast<i32>(a)}'
run trap-u32-shr-dead 101 'pub fn main()->i32{let x:=1u32;let y:=32u32;let z:=x>>y;ret 42}'
run trap-u32-shl-dead 101 'pub fn main()->i32{let x:=1u32;let y:=32u32;let z:=x<<y;ret 42}'
run trap-u32-div-dead 101 'pub fn main()->i32{let x:=42u32;let y:=0u32;let z:=x/y;ret 42}'
run trap-u32-mod-dead 101 'pub fn main()->i32{let x:=42u32;let y:=0u32;let z:=x%y;ret 42}'
run trap-cast-i32-u32-negative 101 'pub fn main()->i32{let x:=-1i32;let y:=cast<u32>(x);ret 42}'
run trap-cast-i64-u32-negative 101 'pub fn main()->i32{let x:=-1i64;let y:=cast<u32>(x);ret 42}'
run trap-cast-i64-u32-high 101 'pub fn main()->i32{let x:=4294967296i64;let y:=cast<u32>(x);ret 42}'
run trap-cast-u64-u32-high 101 'pub fn main()->i32{let x:=4294967296u64;let y:=cast<u32>(x);ret 42}'
run trap-cast-u32-i32-high 101 'pub fn main()->i32{let x:=4294967295u32;let y:=cast<i32>(x);ret 42}'
run trap-prior-i32-div-dead 101 'pub fn main()->i32{let a:=1;let b:=0;let c:=a/b;ret 42}'
run trap-prior-i64-shift-dead 101 'pub fn main()->i32{let a:=1i64;let b:=64i64;let c:=a<<b;ret 42}'
reject literal-u32-overflow 'pub fn main()->i32{let x:=4294967296u32;ret 42}'
reject negative-u32-literal 'pub fn main()->i32{let x:=-1u32;ret 42}'
reject mismatched-compare 'pub fn main()->i32{let x:=42u32;if x==42i32{ret 42}ret 1}'
reject mismatched-function-arg 'fn f(x:u32)->i32{ret 42}pub fn main()->i32{ret f(42i32)}'
reject invalid-u16 'pub fn main()->i32{let x:=42u16;ret 42}'
reject invalid-implicit-return 'pub fn main()->i32{ret 42u32}'
reject invalid-assignment 'pub fn main()->i32{var x:=1u32;x=2i32;ret 42}'
# Deterministic native image output from exactly the same source twice.
printf 'pub fn main()->i32{let x:=4294967295u32;let y:=cast<u64>(x);if y==4294967295u64{ret 42}ret 1}\n' > "$work/case.kru"
./kru build "$work/case.kru" "$work/one.elf"
./kru build "$work/case.kru" "$work/two.elf"
cmp "$work/one.elf" "$work/two.elf"
rc=0; "$work/two.elf" || rc=$?
[[ $rc == 42 ]] || exit 1
echo "R58.3 PASS: $pass native executions/traps; $rejected atomic rejections; deterministic ELF; host tools blocked"
