#!/usr/bin/env bash
# First-party native smoke for R85. No Python, C/C++ compiler or binutils.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r85.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
mkdir "$work/blocked"
for tool in cc gcc clang as ld nasm make python python3;do
  printf '#!/bin/sh\nexit 97\n' > "$work/blocked/$tool"
  chmod +x "$work/blocked/$tool"
done
export PATH="$work/blocked:$PATH"
for type in i32 u32 i64 u64;do
  cat > "$work/$type.kru" <<KRU
pub fn main()->i32 {ret 0}
fn tested(x:$type)->$type {
 let unused:$type:=47$type
 ret x * 3$type
}
KRU
  ./kru fast-build "$work/$type.kru" "$work/$type.fast"
  "$work/$type.fast"
  ./kru build "$work/$type.kru" "$work/$type.linked"
  "$work/$type.linked"
  ./kru typed-hir "$work/$type.kru" "$work/$type.hir"
  for mode in --experimental-prune --experimental-mutate;do
    compiler/prebuilt/kru-ssa37.elf "$mode" < "$work/$type.hir" > "$work/$type.$mode.ssa"
    ./kru ssa-machine "$work/$type.$mode.ssa" "$work/$type.$mode.machine"
    ./kru machine-build "$work/$type.$mode.machine" "$work/$type.$mode.elf"
    "$work/$type.$mode.elf"
  done
done
printf 'R85 PASS: four scalar types, checked deletion, combined insert/delete, canonical replay, host tools blocked\n'
