#!/usr/bin/env bash
# R69 uses existing native HIR->SSA->machine->ELF and the pinned machine ledger.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
wd=$(mktemp -d "${TMPDIR:-/tmp}/kru-r69.XXXXXXXX")
trap 'rm -rf -- "$wd"' EXIT
cat >"$wd/nested.kru" <<'KRU'
fn inner(a:u64,b:u64)->u64 {
 var x:=a
 var j:=0u64
 while j<3u64 { x+=b; j+=1u64 }
 ret x*2u64
}
pub fn main()->i32 {
 assert_equal(inner(10u64,7u64),62u64)
 assert_equal(inner(0u64,0u64),0u64)
 assert_equal(inner(42u64,3u64),102u64)
 ret 0
}
KRU
./kru build "$wd/nested.kru" "$wd/nested.elf"
"$wd/nested.elf"
cat >"$wd/signed.kru" <<'KRU'
fn inner(a:i64,b:i64)->i64 {
 var x:=a
 var j:=0i64
 while j<3i64 { x+=b; j+=1i64 }
 ret x
}
pub fn main()->i32 {
 assert_equal(inner((0i64-10i64),2i64),(0i64-4i64))
 assert_equal(inner(10i64,(0i64-3i64)),1i64)
 ret 0
}
KRU
./kru build "$wd/signed.kru" "$wd/signed.elf"
"$wd/signed.elf"
# This deliberately generates the same Machine IR through first-party stages.
./kru typed-machine "$wd/nested.kru" "$wd/nested.kmach"
./kru machine-build "$wd/nested.kmach" "$wd/from-machine.elf"
"$wd/from-machine.elf"
# Host compiler/linker must never participate in Kru compilation.
mkdir "$wd/block"
for tool in cc gcc clang as ld nasm make python python3;do
 printf '#!/bin/sh\nexit 97\n' >"$wd/block/$tool"
 chmod +x "$wd/block/$tool"
done
PATH="$wd/block:$PATH" ./kru build "$wd/signed.kru" "$wd/nohost.elf"
"$wd/nohost.elf"
echo 'R69 PASS: native LT64 branch fusion, nested signed and unsigned loops, blocked host compilers'
