#!/usr/bin/env bash
# First-party native R90 SSA def-use graph check. No development toolchain.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r90.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
mkdir "$work/blocked"
for t in cc gcc clang as ld nasm make python python3; do
  printf '#!/bin/sh\nexit 97\n' > "$work/blocked/$t"
  chmod +x "$work/blocked/$t"
done
export PATH="$work/blocked:$PATH"
for ty in i32 u32 i64 u64;do
  cat > "$work/test.kru" <<KRU
fn formula(x:$ty, y:$ty, n:u32)->$ty {
  var v:$ty:=x+y
  var i:u32:=0u32
  loop {
    if i>=n {break}
    v+=x
    i+=1u32
  }
  ret v
}
pub fn main()->i32 {ret 0}
KRU
  ./kru typed-hir "$work/test.kru" "$work/test.hir"
  compiler/prebuilt/kru-ssa37.elf < "$work/test.hir" > "$work/test.ssa"
  compiler/prebuilt/kru-ssa37.elf --experimental-ssa-graph < "$work/test.ssa" > "$work/test.graph"
  compiler/prebuilt/kru-ssa37.elf --experimental-ssa-graph < "$work/test.ssa" > "$work/test2.graph"
  cmp "$work/test.graph" "$work/test2.graph"
  test "$(wc -c < "$work/test.graph")" -gt 40
  # The new flag must not modify source -> canonical SSA semantics.
  compiler/prebuilt/kru-ssa37.elf --experimental-ssa-graph < "$work/test.hir" > "$work/unchanged.ssa"
  cmp "$work/test.ssa" "$work/unchanged.ssa"
  compiler/prebuilt/kru-ssa37.elf < "$work/test.ssa" > "$work/default.mach"
  compiler/prebuilt/kru-ssa37.elf --experimental-ssa-demand < "$work/test.ssa" > "$work/demand.mach"
  ./kru machine-build "$work/default.mach" "$work/default.elf"
  ./kru machine-build "$work/demand.mach" "$work/demand.elf"
  "$work/default.elf"
  "$work/demand.elf"
  ./kru fast-build "$work/test.kru" "$work/direct.elf"
  "$work/direct.elf"
done
printf 'R90 PASS: native graph snapshots, four widths, no host tools, canonical replay and default codegen\n'
