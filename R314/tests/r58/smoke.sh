#!/usr/bin/env bash
# R58 native actual-CLI checks; no C, GCC, Python, assemblers or linkers allowed.
set -euo pipefail
cd "$(dirname "$0")/../.."
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r58-smoke.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
mkdir "$work/blocked"
for name in gcc cc clang make as ld nasm python python3; do
 cat > "$work/blocked/$name" <<'BLOCK'
#!/bin/sh
echo "HOST TOOL INVOKED: $0" >&2
exit 97
BLOCK
 chmod +x "$work/blocked/$name"
done
export PATH="$work/blocked:$PATH"
check() {
 local title=$1 source=$2 expected=$3 code=0
 printf '%s\n' "$source" > "$work/program.kru"
 ./kru build "$work/program.kru" "$work/prog.elf" > "$work/stdout" 2> "$work/stderr" || { cat "$work/stderr" >&2; echo "BUILD FAIL: $title" >&2; exit 1; }
 "$work/prog.elf" > "$work/run-out" 2> "$work/run-err" || code=$?
 [[ $code -eq $expected ]] || { echo "RUN FAIL: $title = $code not $expected" >&2; exit 1; }
 printf 'PASS %s\n' "$title"
}
# Four more user-defined functions than R57's old ceiling.
{
  for i in $(seq 0 14); do printf 'fn f%d(x:i64)->i64{ret x+1}\n' "$i"; done
  printf 'pub fn main()->i64{ret f14(41)}\n'
} > "$work/program.kru"
./kru build "$work/program.kru" "$work/prog.elf"
rc=0
"$work/prog.elf" || rc=$?
[[ $rc -eq 42 ]] || { echo "FAIL 16-function native unit ($rc)" >&2; exit 1; }
echo 'PASS 16-function native HIR and ABI'
check 'R57 i32 unchanged' 'pub fn main()->i32{var x:=40; x+=2; ret x}' 42
check 'i64 full domain and wrap' 'pub fn main()->i64{let x:i64:=9223372036854775807; if x+1 == -9223372036854775808 { ret 42 } ret 1}' 42
check 'i64 signed comparison' 'pub fn main()->i64{if -8000000000000 < 9000000000000 {ret 42} ret 1}' 42
check 'i64 division and remainder' 'pub fn main()->i64{let x:i64:=-17; if x / 3 == -5 && x % 3 == -2 {ret 42} ret 1}' 42
check 'i64 function ABI' 'fn half(x:i64)->i64{ret x/2} pub fn main()->i64{if half(8000000000)==4000000000{ret 42} ret 1}' 42
check 'u64 full unsigned comparison' 'pub fn main()->u64{if 18446744073709551615 > 9223372036854775807 {ret 42} ret 1}' 42
check 'u64 division and remainder' 'pub fn main()->u64{let x:u64:=18446744073709551615; if x / 3 == 6148914691236517205 && x % 3 == 0 {ret 42} ret 1}' 42
check 'u64 logical shift' 'pub fn main()->u64{let x:u64:=0xffffffffffffffff; if x>>63==1{ret 42} ret 1}' 42
check 'u64 wrap multiplication' 'pub fn main()->u64{let x:u64:=0xffffffffffffffff; if x*3 == 0xfffffffffffffffd{ret 42} ret 1}' 42
check 'native 64-bit checked shift' 'pub fn main()->u64{let x:u64:=1; ret x<<64}' 101
check 'native 64-bit overflow panic' 'pub fn main()->i64{ret -9223372036854775808 / -1}' 101
check 'native division zero panic' 'pub fn main()->i64{ret 42 / 0}' 101
# Explicit invalid cross-width syntax preserves existing output atomically.
printf KEEP > "$work/prog.elf"
printf '%s\n' 'fn f(x:i64)->i64{ret x} pub fn main()->i32{ret f(42)}' > "$work/program.kru"
if ./kru build "$work/program.kru" "$work/prog.elf" >/dev/null 2>&1; then echo 'FAIL accepted cross-width call' >&2;exit 1;fi
[[ $(cat "$work/prog.elf") == KEEP ]] || { echo 'FAIL overwrote output on invalid source' >&2; exit 1; }
echo 'PASS fail-atomic cross-width call rejection'
echo 'R58 SMOKE PASS: normal native CLI with host compiler/toolchain/python blocked'
