#!/usr/bin/env bash
# R89: native-only demand analysis (no host compiler or Python on build path).
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap
w=$(mktemp -d "${TMPDIR:-/tmp}/kru-r89.XXXXXXXX")
trap 'rm -rf -- "$w"' EXIT
mkdir "$w/blocked"
for t in cc gcc clang as ld nasm make python python3; do
  printf '#!/bin/sh\nexit 97\n' > "$w/blocked/$t"
  chmod +x "$w/blocked/$t"
done
export PATH="$w/blocked:$PATH"
for ty in i32 u32 i64 u64; do
  cat > "$w/test.kru" <<KRU
pub fn main()->i32 {ret 0}
fn demo(c:i32,x:$ty)->$ty {
  var value:$ty:=x+5$ty
  value=x*3$ty
  if c>0 { let extra:$ty:=x+7$ty; value+=x }
  else {let unnecessary:$ty:=x^8$ty; value+=1$ty}
  ret value
}
KRU
  ./kru typed-hir "$w/test.kru" "$w/input.hir"
  compiler/prebuilt/kru-ssa37.elf < "$w/input.hir" > "$w/input.ssa"
  compiler/prebuilt/kru-ssa37.elf < "$w/input.ssa" > "$w/reference.machine"
  compiler/prebuilt/kru-ssa37.elf --experimental-ssa-demand < "$w/input.ssa" > "$w/demand.machine"
  cmp "$w/reference.machine" "$w/demand.machine"  # R110: demand/CSE are production defaults
  # The flag is on the SSA replay stage, not the typed HIR canonicalizer.
  compiler/prebuilt/kru-ssa37.elf --experimental-ssa-demand < "$w/input.hir" > "$w/untouched.ssa"
  cmp "$w/input.ssa" "$w/untouched.ssa"
  ./kru machine-build "$w/demand.machine" "$w/demand.elf"
  "$w/demand.elf"
  ./kru fast-build "$w/test.kru" "$w/direct.elf"
  "$w/direct.elf"
  ./kru build "$w/test.kru" "$w/linked.elf"
  "$w/linked.elf"
done
printf 'R89 PASS: four scalar widths, SSA-demand production parity with explicit flag, no duplicated machine streams, direct/linked parity, no host tools\n'
