#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
wd=$(mktemp -d "${TMPDIR:-/tmp}/kru-r70.XXXXXXXX")
trap 'rm -rf -- "$wd"' EXIT
cat > "$wd/licm.kru" <<'KRU'
fn work(a:u64,b:u64,n:u64)->u64 {
 var sum:=0u64
 var i:=0u64
 while i<n {
  let p:=a*b
  sum+=p
  i+=1u64
 }
 ret sum
}
pub fn main()->i32 {
 assert_equal(work(7u64,9u64,10u64),630u64)
 assert_equal(work(7u64,9u64,0u64),0u64)
 assert_equal(work(0u64,9u64,100u64),0u64)
 ret 0
}
KRU
./kru build "$wd/licm.kru" "$wd/licm"
"$wd/licm"
./kru typed-ssa "$wd/licm.kru" "$wd/licm.ssa"
./kru ssa-machine "$wd/licm.ssa" "$wd/licm.kmach"
./kru machine-build "$wd/licm.kmach" "$wd/replayed"
"$wd/replayed"
cat > "$wd/trap.kru" <<'KRU'
fn work(a:u64,b:u64,n:u64)->u64 {
 var i:=0u64
 var sum:=0u64
 while i<n {let p:=a/b;sum+=p;i+=1u64}
 ret sum
}
pub fn main()->i32 {
 assert_equal(work(7u64,0u64,0u64),0u64)
 ret 0
}
KRU
./kru build "$wd/trap.kru" "$wd/trap"
"$wd/trap"
# Different loop-counter and accumulation widths must NOT be folded.
cat > "$wd/mixed.kru" <<'KRU'
fn work(a:u64,b:u64,n:i32)->u64 {
 var sum:=0u64
 var i:=0i32
 while i<n {
  let p:=a*b
  sum+=p
  i+=1i32
 }
 ret sum
}
pub fn main()->i32 {
 assert_equal(work(7u64,9u64,10i32),630u64)
 assert_equal(work(7u64,9u64,(0i32-5i32)),0u64)
 ret 0
}
KRU
./kru build "$wd/mixed.kru" "$wd/mixed"
"$wd/mixed"
mkdir "$wd/block"
for cmd in cc gcc clang as ld nasm make python python3; do
 printf '#!/bin/sh\nexit 97\n' > "$wd/block/$cmd"
 chmod +x "$wd/block/$cmd"
done
PATH="$wd/block:$PATH" ./kru build "$wd/licm.kru" "$wd/nohost"
"$wd/nohost"
echo 'R70 PASS: typed HIR LICM, SSA canonical replay, safe zero-trip panic, no host compiler'
