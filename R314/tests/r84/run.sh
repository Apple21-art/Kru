#!/usr/bin/env bash
# R84 released native-only smoke: the host assembler, linker, Python and C
# compilers are deliberately inaccessible. Tests pin/reconstruct native bytes.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r84.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
mkdir "$work/blocked"
for tool in cc gcc clang as ld nasm make python python3;do
  printf '#!/bin/sh\nexit 97\n' > "$work/blocked/$tool"
  chmod +x "$work/blocked/$tool"
done
export PATH="$work/blocked:$PATH"
for kind in i32 u32 i64 u64;do
  cat > "$work/$kind.kru" <<KRU
pub fn main()->i32 {
    ret 0
}
fn triple(x:$kind)->$kind {
    ret x * 3$kind
}
KRU
  ./kru fast-build "$work/$kind.kru" "$work/$kind.fast"
  "$work/$kind.fast"
  ./kru build "$work/$kind.kru" "$work/$kind.linked"
  "$work/$kind.linked"
  ./kru build "$work/$kind.kru" "$work/$kind.again"
  cmp "$work/$kind.linked" "$work/$kind.again"
  ./kru typed-ssa "$work/$kind.kru" "$work/$kind.ssa"
  ./kru ssa-machine "$work/$kind.ssa" "$work/$kind.mach"
  ./kru machine-build "$work/$kind.mach" "$work/$kind.replay"
  "$work/$kind.replay"
done
# The experimental native stage rewrite must work without any host compiler.
./kru typed-hir "$work/u64.kru" "$work/growth.hir"
compiler/prebuilt/kru-ssa37.elf --experimental-growth < "$work/growth.hir" > "$work/growth.ssa"
./kru ssa-machine "$work/growth.ssa" "$work/growth.mach"
./kru machine-build "$work/growth.mach" "$work/growth.elf"
"$work/growth.elf"
printf 'R84 PASS: four scalar widths, direct and linked native builds, deterministic binaries, canonical SSA replay, first-party bootstrap, host compilers blocked\n'
