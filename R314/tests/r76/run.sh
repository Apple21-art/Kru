#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
wd=$(mktemp -d "${TMPDIR:-/tmp}/kru-r76.XXXXXXXX")
trap 'rm -rf -- "$wd"' EXIT
cat >"$wd/reuse.kru" <<'KRU'
fn repeated(a:u64,n:u64)->u64 {
 var sum:=0u64
 var i:=0u64
 while i<n {
   let p:=a+i
   let q:=i+3u64
   let x:=p*q
   let y:=p*q
   sum+=x
   sum+=y
   i+=1u64
 }
 ret sum
}
fn blocked(a:u64,n:u64)->u64 {
 var sum:=0u64
 var i:=0u64
 var v:=a
 while i<n {
   let x:=v+i
   v+=1u64
   let y:=v+i
   sum+=x
   sum+=y
   i+=1u64
 }
 ret sum
}
pub fn main()->i32 {
 assert_equal(repeated(7u64,10u64),1890u64)
 assert_equal(repeated(7u64,0u64),0u64)
 assert_equal(blocked(7u64,10u64),330u64)
 ret 0
}
KRU
./kru fast-build "$wd/reuse.kru" "$wd/direct"
./kru build "$wd/reuse.kru" "$wd/linked"
"$wd/direct"
"$wd/linked"
./kru typed-ssa "$wd/reuse.kru" "$wd/reuse.ssa"
./kru ssa-machine "$wd/reuse.ssa" "$wd/reuse.mach"
./kru machine-build "$wd/reuse.mach" "$wd/replayed"
"$wd/replayed"
# The shipped first-party compiler stages must be independent of host GCC,
# Clang, as, ld and the developer-only Python oracles.
mkdir -p "$wd/blocked"
for t in gcc clang cc as ld make nasm python python3; do
 printf '#!/bin/sh\nexit 91\n' > "$wd/blocked/$t"
 chmod +x "$wd/blocked/$t"
done
PATH="$wd/blocked:$PATH" ./kru fast-build "$wd/reuse.kru" "$wd/nohost"
"$wd/nohost"
echo 'R76 PASS: native CSE, mutation fallback, typed SSA replay, first-party no-host build'
