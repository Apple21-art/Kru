#!/usr/bin/env bash
# R67: native-only, first-party copy-chain call elimination.
set -euo pipefail
cd -- "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
wd=$(mktemp -d "${TMPDIR:-/tmp}/kru-r67.XXXXXXXX")
trap 'rm -rf -- "$wd"' EXIT
cat >"$wd/chain.kru" <<'KRU'
fn chain_add(a:i64,b:i64)->i64 {
 let x:=a
 let y:=x
 let q:=b
 let r:=y+q
 let s:=r
 ret s
}
fn identity(a:u64)->u64 {
 let x:=a
 let y:=x
 let z:=y
 ret z
}
fn branch(a:i64,b:i64)->i64 {
 if a > 0i64 { ret a+b }
 ret a
}
pub fn main()->i32 {
 assert_equal(chain_add(24i64,18i64),42i64)
 assert_equal(chain_add((0i64-19i64),11i64),(0i64-8i64))
 assert_equal(identity(18446744073709551615u64),18446744073709551615u64)
 assert_equal(branch(1i64,41i64),42i64)
 ret 0
}
KRU
./kru typed-hir "$wd/chain.kru" "$wd/original.hir"
./kru typed-ssa "$wd/chain.kru" "$wd/optimized.ssa"
# The wire format exposes original HIR at SSA offset +32.
count_calls() {
 local name=$1 offset=$2 nf n start i op count=0
 nf=$(od -An -tu4 -j "$((offset+8))" -N4 "$name")
 n=$(od -An -tu4 -j "$((offset+12))" -N4 "$name")
 start=$((offset+16+8*nf))
 for ((i=0;i<n;i++));do
   op=$(od -An -tu1 -j "$((start+8*i))" -N1 "$name")
   (( op != 5 )) || count=$((count+1))
 done
 printf '%d' "$count"
}
before=$(count_calls "$wd/original.hir" 0)
after=$(count_calls "$wd/optimized.ssa" 32)
(( before >= after+3 )) || { echo "R67 inline count failed: $before -> $after" >&2;exit 1; }
./kru build "$wd/chain.kru" "$wd/chain.elf"
"$wd/chain.elf"
# Trapping computation must remain observable when its value is not returned.
cat >"$wd/trap.kru" <<'KRU'
fn dangerous(a:i64,b:i64)->i64 {
 let unused:=a/b
 ret a
}
pub fn main()->i32 { ret cast<i32>(dangerous(10i64,0i64)) }
KRU
./kru typed-ssa "$wd/trap.kru" "$wd/trap.ssa"
./kru build "$wd/trap.kru" "$wd/trap.elf"
set +e
"$wd/trap.elf" >"$wd/out" 2>"$wd/err"
rc=$?
set -e
[[ $rc == 101 ]] || { echo "R67 dropped a trapping calculation ($rc)" >&2;exit 1; }
grep -q 'kru:' "$wd/err" || { echo 'R67 panic missing diagnostics' >&2;exit 1; }
# GCC/Clang/Python are not used by normal compilation.
mkdir "$wd/block"
for name in cc gcc clang as ld nasm make python python3;do
 printf '#!/bin/sh\nexit 97\n' >"$wd/block/$name"
 chmod +x "$wd/block/$name"
done
PATH="$wd/block:$PATH" ./kru build "$wd/chain.kru" "$wd/nohost.elf"
"$wd/nohost.elf"
printf 'R67 native PASS: %s -> %s calls; arithmetic, full-width, guarded control flow, observable panic, no-host build\n' "$before" "$after"
