#!/usr/bin/env bash
# Verify pinned native object with all host compiler and interpreter tools blocked.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r107.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
mkdir "$work/blocked"
for tool in cc gcc clang as ld nasm make python python3;do
 printf '#!/bin/sh\nexit 97\n' > "$work/blocked/$tool"
 chmod +x "$work/blocked/$tool"
done
export PATH="$work/blocked:$PATH"
./kru runtime object bigint53 "$work/first.o"
./kru runtime object bigint53 "$work/second.o"
cmp "$work/first.o" "$work/second.o"
# This is the maintained native-reconstruction contract. The R107 object
# remains an immutable historical comparator, not the identity of new releases.
expected_bigint=
while read -r family img bundle ih bh oh;do
 [[ $family != bigint53 ]] || expected_bigint=$oh
done < runtime/objects.tsv
[[ -n $expected_bigint ]]
printf '%s  %s\n' "$expected_bigint" "$work/first.o" | sha256sum -c - >/dev/null
for width in 32 64; do
 ./kru fast-build "tests/r95/affine-u${width}.kru" "$work/direct"
 "$work/direct"
 ./kru build "tests/r95/affine-u${width}.kru" "$work/linked"
 "$work/linked"
done
printf 'R107 PASS native pinned object and native compiler without host toolchain\n'
