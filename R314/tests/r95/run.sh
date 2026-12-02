#!/usr/bin/env bash
# R95 native-only smoke: no C/Python/host assembler/linker in Kru production path.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r95.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
mkdir -p "$work/blocked"
for tool in cc gcc clang as ld nasm make python python3;do
  printf '#!/bin/sh\nexit 97\n' > "$work/blocked/$tool"
  chmod +x "$work/blocked/$tool"
done
export PATH="$work/blocked:$PATH"
./kru runtime object bigint53 "$work/bigint53.o"
[[ -s "$work/bigint53.o" ]]
./kru runtime object bigint53 "$work/bigint53-second.o"
cmp "$work/bigint53.o" "$work/bigint53-second.o"
for width in 32 64;do
  ./kru fast-build "tests/r95/affine-u${width}.kru" "$work/direct"
  "$work/direct"
  ./kru build "tests/r95/affine-u${width}.kru" "$work/linked"
  "$work/linked"
done
[[ $(./kru --version) == "Kru $(<VERSION) "* ]]
printf 'R95 PASS: R0/R2 pinned BigInt, 32/64-bit affine operations, no host toolchain\n'
