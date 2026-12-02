#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p build
scratch=$(mktemp -d build/.bigint53-test.XXXXXXXX)
trap 'rm -rf -- "$scratch"' EXIT
./kru native-bootstrap >/dev/null
./kru bigint53-object "$scratch/libkru_bigint53.o"
[[ -z $(nm -u "$scratch/libkru_bigint53.o") ]]
readelf -SW "$scratch/libkru_bigint53.o" | grep -q '\.note.GNU-stack'
cc -shared -nostdlib -o "$scratch/libkru_bigint53.so" "$scratch/libkru_bigint53.o"
python3 tests/bigint53/test_bigint.py "$scratch/libkru_bigint53.so"
python3 tests/bigint53/million_bits.py "$scratch/libkru_bigint53.so"
cc -O2 -std=c11 -Wall -Wextra -Werror -Iinclude tests/bigint53/resource.c "$scratch/libkru_bigint53.o" -o "$scratch/resource"
"$scratch/resource"
printf 'R53 PASS: BigInt native ABI; pinned bytes; exact oracle; resource lifecycle\n'
