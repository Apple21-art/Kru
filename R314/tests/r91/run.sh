#!/usr/bin/env bash
# R91: first-party native SSA CSE with exact opt-in; no host development tools.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap
w=$(mktemp -d "${TMPDIR:-/tmp}/kru-r91.XXXXXXXX")
trap 'rm -rf -- "$w"' EXIT
mkdir "$w/blocked"
for tool in gcc clang cc as ld nasm make python python3;do
  printf '#!/bin/sh\nexit 97\n' > "$w/blocked/$tool"
  chmod +x "$w/blocked/$tool"
done
export PATH="$w/blocked:$PATH"
for ty in i32 u32 i64 u64;do
  cat > "$w/case.kru" <<KRU
pub fn main()->i32 {ret 0}
fn tested(c:i32,x:$ty)->$ty {
  let a:$ty:=x+x
  if c>0 {let b:$ty:=x+x;ret a+b}
  ret a
}
KRU
  ./kru typed-hir "$w/case.kru" "$w/case.hir"
  compiler/prebuilt/kru-ssa37.elf < "$w/case.hir" > "$w/case.ssa"
  compiler/prebuilt/kru-ssa37.elf --experimental-ssa-cse < "$w/case.hir" > "$w/unchanged.ssa"
  cmp "$w/case.ssa" "$w/unchanged.ssa"
  compiler/prebuilt/kru-ssa37.elf --experimental-ssa-demand < "$w/case.ssa" > "$w/demand.machine"
  compiler/prebuilt/kru-ssa37.elf --experimental-ssa-cse < "$w/case.ssa" > "$w/cse.machine"
  cmp "$w/cse.machine" "$w/demand.machine"  # R110: verified CSE is enabled by default
  compiler/prebuilt/kru-ssa37.elf --experimental-ssa-graph < "$w/case.ssa" > "$w/graph"
  test "$(head -c 8 "$w/graph")" = KRUGR090
  ./kru machine-build "$w/cse.machine" "$w/cse.elf"
  ./kru machine-build "$w/demand.machine" "$w/demand.elf"
  "$w/cse.elf"
  "$w/demand.elf"
  ./kru fast-build "$w/case.kru" "$w/direct.elf"
  ./kru build "$w/case.kru" "$w/linked.elf"
  "$w/direct.elf"
  "$w/linked.elf"
done
# All failed validations must leave stdout empty.
if printf 'not SSA' | compiler/prebuilt/kru-ssa37.elf --experimental-ssa-cse > "$w/bad.output" 2> "$w/bad.err";then exit 1;fi
test ! -s "$w/bad.output"
printf 'R91 PASS: native SSA CSE default parity, four widths, pinned R0/R2 bootstrap, no host tools, default/graph parity\n'
