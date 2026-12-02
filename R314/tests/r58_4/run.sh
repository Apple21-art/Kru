#!/usr/bin/env bash
# R58.4: 32-function ceiling, high-index ABI/SSA parameters, CFG joins,
# mixed integer types, deterministic output, fail-atomic rejection.
# Normal compiler uses pinned native image reconstruction only.
set -euo pipefail
cd "$(dirname "$0")/../.."
scratch=$(mktemp -d "${TMPDIR:-/tmp}/kru-r584.XXXXXXXX")
trap 'rm -rf -- "$scratch"' EXIT
mkdir "$scratch/blocked"
for binary in cc gcc clang as ld nasm make python python3;do
 printf '#!/bin/sh\nexit 97\n' > "$scratch/blocked/$binary"
 chmod +x "$scratch/blocked/$binary"
done
export PATH="$scratch/blocked:$PATH"
check(){
 local wanted=$1 label=$2 rc=0
 ./kru build "$scratch/program.kru" "$scratch/a.elf" || { echo "R58.4 $label compile rejected" >&2; exit 1; }
 "$scratch/a.elf" || rc=$?
 [[ $rc == "$wanted" ]] || { echo "R58.4 $label exit $rc != $wanted" >&2; exit 1; }
 ./kru build "$scratch/program.kru" "$scratch/b.elf"
 cmp "$scratch/a.elf" "$scratch/b.elf" || { echo "R58.4 nondeterministic $label" >&2;exit 1; }
}
for n in 17 24 32;do
 : > "$scratch/program.kru"
 for ((i=1; i<n; i++));do
   if (( i == n-1 )); then
     printf 'fn f%d(x:i64,y:u32)->i64{var a:=x;var j:=0u32;while j<y{a+=1i64;j+=1u32}ret a}\n' "$i" >> "$scratch/program.kru"
   else
     printf 'fn f%d()->i32{ret %di32}\n' "$i" "$i" >> "$scratch/program.kru"
   fi
 done
 printf 'pub fn main()->i32{if f%d(38i64,4u32)==42i64{ret 42}ret 1}\n' "$((n-1))" >> "$scratch/program.kru"
 check 42 "$n-mixed-loop-phi"
done
# Main located last forces highest-index original function to become ID 0.
: > "$scratch/program.kru"
for ((i=1; i<32; i++));do
 if ((i==31));then
  printf 'fn f31(a0:i32,a1:i32,a2:i32,a3:i32,a4:i32,a5:i32,a6:i32,a7:i32,a8:i32,a9:i32,a10:i32,a11:i32)->i32{var x:=a11;if a0<a1{x=x+1}else{x=x+2}ret x}\n' >> "$scratch/program.kru"
 else
  printf 'fn f%d()->i32{ret %di32}\n' "$i" "$i" >> "$scratch/program.kru"
 fi
done
printf 'pub fn main()->i32{ret f31(1,2,3,4,5,6,7,8,9,10,11,41)}\n' >> "$scratch/program.kru"
check 42 high-param-id-1023
# Exercise the enlarged SSA HIR witness buffer beyond the old 2184-byte
# limit. A 32-function/252-record input occupies 2288 bytes and must compile.
: > "$scratch/program.kru"
for ((i=1; i<32; i++));do
 printf 'fn f%d()->i32{ret %di32}\n' "$i" "$i" >> "$scratch/program.kru"
done
printf 'pub fn main()->i32{' >> "$scratch/program.kru"
for ((i=0; i<62; i++));do
 printf 'let x%d:=1;' "$i" >> "$scratch/program.kru"
done
printf 'ret 42}\n' >> "$scratch/program.kru"
check 42 full-hir-witness
# Restore the 32-function twelve-argument fixture for rejection checks.
: > "$scratch/program.kru"
for ((i=1; i<32; i++));do
 if ((i==31));then
  printf 'fn f31(a0:i32,a1:i32,a2:i32,a3:i32,a4:i32,a5:i32,a6:i32,a7:i32,a8:i32,a9:i32,a10:i32,a11:i32)->i32{var x:=a11;if a0<a1{x=x+1}else{x=x+2}ret x}\n' >> "$scratch/program.kru"
 else
  printf 'fn f%d()->i32{ret %di32}\n' "$i" "$i" >> "$scratch/program.kru"
 fi
done
printf 'pub fn main()->i32{ret f31(1,2,3,4,5,6,7,8,9,10,11,41)}\n' >> "$scratch/program.kru"
check 42 high-param-restored
# The limit was increased to 256 in R161; test 257 functions
# independently of the version banner rather than hardcoding a version list.
cp "$scratch/a.elf" "$scratch/sentinel.elf"
cp "$scratch/program.kru" "$scratch/invalid.kru"
for ((j=32;j<256;j++)); do
  printf 'fn capacity_%d()->i32{ret %d}\n' "$j" "$j" >> "$scratch/invalid.kru"
done
printf 'fn extra()->i32{ret 0}\n' >> "$scratch/invalid.kru"
if ./kru build "$scratch/invalid.kru" "$scratch/sentinel.elf" >"$scratch/stdout" 2>"$scratch/stderr";then
 echo 'R58.4 accepted a function beyond the current limit' >&2;exit 1
fi
cmp "$scratch/sentinel.elf" "$scratch/a.elf" || { echo 'R58.4 clobbered output' >&2;exit 1; }
# Cross-type implicit-call coercion must still fail atomically.
sed 's/ret f31(1,2,3,4,5,6,7,8,9,10,11,41)/ret f31(1u32,2,3,4,5,6,7,8,9,10,11,41)/' "$scratch/program.kru" > "$scratch/invalid.kru"
if ./kru build "$scratch/invalid.kru" "$scratch/sentinel.elf" >"$scratch/stdout" 2>"$scratch/stderr";then
 echo 'R58.4 accepted wrong argument type' >&2;exit 1
fi
cmp "$scratch/sentinel.elf" "$scratch/a.elf" || { echo 'R58.4 clobbered output' >&2;exit 1; }
echo 'R58.4 PASS: 17/24/32 native functions; 252-record HIR; high-index mixed ABI, PHIs, 12 args; deterministic ELF; rejection atomicity; host tools blocked'
