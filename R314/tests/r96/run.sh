#!/usr/bin/env bash
# Kru native-only production smoke: development C/Python tools explicitly blocked.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r96.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
mkdir -p "$work/blocked"
for tool in cc gcc clang as ld nasm make python python3;do
 printf '#!/bin/sh\nexit 97\n' > "$work/blocked/$tool"
 chmod +x "$work/blocked/$tool"
done
export PATH="$work/blocked:$PATH"
./kru runtime object bigint53 "$work/bigint.o"
./kru runtime object bigint53 "$work/second.o"
cmp "$work/bigint.o" "$work/second.o"
for width in 32 64;do
 ./kru fast-build "tests/r95/affine-u${width}.kru" "$work/direct"
 "$work/direct"
 ./kru build "tests/r95/affine-u${width}.kru" "$work/linked"
 "$work/linked"
done
[[ $(./kru --version) == "Kru $(<VERSION) "* ]]
printf 'R96 PASS: pinned recursive division object, unchanged native Kru compilation, no host tools\n'
