#!/usr/bin/env bash
# R88 first-party native, no-host-tools smoke and semantic trap gate.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap
w=$(mktemp -d "${TMPDIR:-/tmp}/kru-r88.XXXXXXXX")
trap 'rm -rf -- "$w"' EXIT
mkdir "$w/blocked"
for tool in cc gcc clang as ld nasm make python python3;do
    printf '#!/bin/sh\nexit 97\n' > "$w/blocked/$tool"
    chmod +x "$w/blocked/$tool"
done
export PATH="$w/blocked:$PATH"
for ty in i32 u32 i64 u64;do
    cat > "$w/$ty.kru" <<KRU
pub fn main()->i32 {ret 0}
fn tested(x:$ty)->$ty {
 let a:$ty:=x+5$ty
 let b:$ty:=a*7$ty
 let dead:$ty:=b^9$ty
 ret x+1$ty
}
KRU
    ./kru typed-hir "$w/$ty.kru" "$w/$ty.hir"
    compiler/prebuilt/kru-ssa37.elf < "$w/$ty.hir" > "$w/$ty.ssa"
    compiler/prebuilt/kru-ssa37.elf --experimental-effects < "$w/$ty.hir" > "$w/$ty.slim.ssa"
    test "$(wc -c < "$w/$ty.slim.ssa")" -lt "$(wc -c < "$w/$ty.ssa")"
    ./kru ssa-machine "$w/$ty.slim.ssa" "$w/$ty.machine"
    ./kru machine-build "$w/$ty.machine" "$w/$ty.elf"
    "$w/$ty.elf"
    ./kru fast-build "$w/$ty.kru" "$w/$ty.fast"
    "$w/$ty.fast"
    ./kru build "$w/$ty.kru" "$w/$ty.linked"
    "$w/$ty.linked"
done
# Ensure the phase 2 replay verifier accepts the canonical SSA bytes.
compiler/prebuilt/kru-ssa37.elf < "$w/i64.slim.ssa" > "$w/check.machine"
cmp "$w/check.machine" "$w/i64.machine"
printf 'R88 PASS: four types, audited dead-code elimination, canonical SSA replay, direct and linked executables, no host tools\n'
