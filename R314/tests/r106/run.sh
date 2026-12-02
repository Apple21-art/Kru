#!/usr/bin/env bash
# Production path: no host compiler/assembler/linker/interpreter during Kru work.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r106.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
mkdir "$work/blocked"
for tool in cc gcc clang as ld nasm make python python3; do
 printf '#!/bin/sh\nexit 97\n' > "$work/blocked/$tool"
 chmod +x "$work/blocked/$tool"
done
export PATH="$work/blocked:$PATH"
./kru runtime object bigint53 "$work/object.o"
./kru runtime object bigint53 "$work/again.o"
cmp "$work/object.o" "$work/again.o"
cmp "$work/object.o" benchmarks/r106/r106-object.o
for width in 32 64; do
 ./kru fast-build "tests/r95/affine-u${width}.kru" "$work/direct"
 "$work/direct"
 ./kru build "tests/r95/affine-u${width}.kru" "$work/linked"
 "$work/linked"
done
printf 'R106 PASS: native-only pinned BigInt, source compiler unchanged, no host compiler tools\n'
