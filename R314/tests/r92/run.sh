#!/usr/bin/env bash
# First-party R92 native graph + stale-handle check; host compilers blocked.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap
w=$(mktemp -d "${TMPDIR:-/tmp}/kru-r92.XXXXXXXX")
trap 'rm -rf -- "$w"' EXIT
mkdir -p "$w/blocked"
for t in gcc clang cc as ld nasm make python python3; do
 printf '#!/bin/sh\nexit 97\n' > "$w/blocked/$t"
 chmod +x "$w/blocked/$t"
done
export PATH="$w/blocked:$PATH"
emit_u32() {
 local n=$1 i b
 for i in 0 1 2 3;do
   b=$(( (n >> (i * 8)) & 255 ))
   printf '%b' "\\$(printf '%03o' "$b")"
 done
}
for ty in i32 u32 i64 u64;do
 cat > "$w/example.kru" <<KRU
pub fn main()->i32 { ret 0 }
fn tested(c:i32,x:$ty)->$ty {
 let a:$ty:=x+x
 if c>0 { let b:$ty:=x+x; ret a+b }
 ret a
}
KRU
 ./kru typed-hir "$w/example.kru" "$w/example.hir"
 compiler/prebuilt/kru-ssa37.elf < "$w/example.hir" > "$w/example.ssa"
 compiler/prebuilt/kru-ssa37.elf --experimental-ssa-txn-graph < "$w/example.ssa" > "$w/example.graph"
 test "$(head -c 8 "$w/example.graph")" = KRUGR092
 n=$(od -An -tu4 -j 36 -N 4 "$w/example.graph" | tr -d ' ')
 test "$n" -gt 0
 id=$(od -An -tu4 -j 64 -N 4 "$w/example.graph" | tr -d ' ')
 gen=$(od -An -tu4 -j 68 -N 4 "$w/example.graph" | tr -d ' ')
 test "$gen" -eq 2
 {
   cat "$w/example.graph"
   emit_u32 "$id"
   emit_u32 "$gen"
   dd if="$w/example.graph" bs=1 skip=24 count=8 status=none
 } > "$w/valid.query"
 test "$(compiler/prebuilt/kru-ssa37.elf --experimental-ssa-check-handle < "$w/valid.query" | od -An -tu1 | tr -d ' ')" = 1
 {
   cat "$w/example.graph"
   emit_u32 "$id"
   emit_u32 1
   dd if="$w/example.graph" bs=1 skip=24 count=8 status=none
 } > "$w/stale.query"
 test "$(compiler/prebuilt/kru-ssa37.elf --experimental-ssa-check-handle < "$w/stale.query" | od -An -tu1 | tr -d ' ')" = 0
 compiler/prebuilt/kru-ssa37.elf --experimental-ssa-cse < "$w/example.ssa" > "$w/example.machine"
 ./kru machine-build "$w/example.machine" "$w/example.elf"
 "$w/example.elf"
 ./kru fast-build "$w/example.kru" "$w/direct.elf"
 "$w/direct.elf"
 compiler/prebuilt/kru-ssa37.elf --experimental-ssa-graph < "$w/example.ssa" > "$w/old.graph"
 test "$(head -c 8 "$w/old.graph")" = KRUGR090
 if printf 'not a graph' | compiler/prebuilt/kru-ssa37.elf --experimental-ssa-check-handle > "$w/bad.output" 2> "$w/bad.err";then exit 1;fi
 test ! -s "$w/bad.output"
done
printf 'R92 PASS: four integer widths, native handle generation checks, no host tools\n'
