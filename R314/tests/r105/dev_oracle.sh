#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
CFLAGS=(-O3 -march=x86-64 -mtune=generic -fno-stack-protector -ffreestanding -fno-builtin -fno-asynchronous-unwind-tables -fno-unwind-tables -fno-ident -fPIC)
cc "${CFLAGS[@]}" -c runtime/bigint53/kru_bigint53.c -o "$work/check.o"
cmp "$work/check.o" benchmarks/r106/r106-object.o
cc "${CFLAGS[@]}" -shared -nostdlib "$work/check.o" -o "$work/r105.so"
cc -O3 tests/r105/gmp_oracle.c "$work/check.o" -lgmp -o "$work/gmp-oracle"
"$work/gmp-oracle" 350
cc -O1 -g -fsanitize=address,undefined -fno-omit-frame-pointer runtime/bigint53/kru_bigint53.c tests/r105/gmp_oracle.c -lgmp -o "$work/sanitized"
ASAN_OPTIONS=detect_leaks=1:abort_on_error=1 UBSAN_OPTIONS=halt_on_error=1 "$work/sanitized" 120
cc -O3 -shared -nostdlib benchmarks/r105/r97-reference.o -o "$work/r97.so"
cc -O3 benchmarks/r105/paired.c -lgmp -ldl -o "$work/paired"
"$work/paired" "$work/r97.so" "$work/r105.so" | tee "$work/paired.csv"
echo 'PASS: R105 oracle and matched comparison, inspect results against GMP (not yet all wins)'
