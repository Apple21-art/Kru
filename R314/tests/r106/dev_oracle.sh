#!/usr/bin/env bash
# Host C/GMP is a development-only comparator; never Kru's production backend.
set -euo pipefail
cd "$(dirname "$0")/../.."
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r106-oracle.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
flags=(-O3 -march=x86-64 -mtune=generic -fno-stack-protector -ffreestanding -fno-builtin -fno-asynchronous-unwind-tables -fno-unwind-tables -fno-ident -fPIC)
cc "${flags[@]}" -c runtime/bigint53/kru_bigint53.c -o "$work/native.o"
cmp "$work/native.o" benchmarks/r106/r106-object.o
[[ -z $(nm -u "$work/native.o") ]]
cc -O3 runtime/bigint53/kru_bigint53.c tests/r106/gmp_oracle.c -lgmp -o "$work/oracle"
"$work/oracle" 1250
cc -O3 runtime/bigint53/kru_bigint53.c tests/r106/legacy_scratch.c -lgmp -o "$work/legacy"
"$work/legacy"
cc -O1 -g -fsanitize=address,undefined -fno-omit-frame-pointer runtime/bigint53/kru_bigint53.c tests/r106/gmp_oracle.c -lgmp -o "$work/asan"
ASAN_OPTIONS=detect_leaks=1:abort_on_error=1 UBSAN_OPTIONS=halt_on_error=1 "$work/asan" 500
cc -shared -nostdlib "${flags[@]}" benchmarks/r106/r105-reference.o -o "$work/r105.so"
cc -shared -nostdlib "${flags[@]}" "$work/native.o" -o "$work/r106.so"
cc -O3 benchmarks/r106/paired.c -lgmp -ldl -o "$work/paired"
"$work/paired" "$work/r105.so" "$work/r106.so" > "$work/paired.csv"
python3 benchmarks/r106/gmp_gate.py "$work/paired.csv" || true
printf 'R106 developer oracle PASS. GMP gate is expected to FAIL until general superiority is demonstrated.\n'
