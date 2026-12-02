#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
./kru native-bootstrap >/dev/null
./kru runtime object bigint53 "$work/bigint.o"
cmp "$work/bigint.o" benchmarks/r106/r106-object.o
for width in 32 64; do
 ./kru fast-build "tests/r95/affine-u${width}.kru" "$work/direct"
 "$work/direct"
done
printf 'PASS native-only R105 BigInt pin and compiler smoke\n'
