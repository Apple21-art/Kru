#!/usr/bin/env bash
# Optional development-only C/GMP/Python oracle. Never part of Kru compilation.
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p build/r97 docs/verification/r97
cflags=(-O3 -march=x86-64 -mtune=generic -fno-stack-protector -ffreestanding -fno-builtin -fno-asynchronous-unwind-tables -fno-unwind-tables -fno-ident -fPIC)
cc "${cflags[@]}" -c runtime/bigint53/kru_bigint53.c -o build/r97/r97-development.o
./kru runtime object bigint53 build/r97/r97-pinned.o
cmp build/r97/r97-development.o build/r97/r97-pinned.o
cc -shared -nostdlib -o build/r97/r97.so build/r97/r97-pinned.o
python3 tests/r97/oracle.py "$PWD/build/r97/r97.so" | tee docs/verification/r97/oracle.json
cc -O2 -fPIC -DKRU_BZ_STRICT -fno-stack-protector -ffreestanding -fno-builtin -c runtime/bigint53/kru_bigint53.c -o build/r97/strict.o
cc -shared -nostdlib -o build/r97/strict.so build/r97/strict.o
python3 tests/r96/recursive_power2.py "$PWD/build/r97/strict.so"
python3 tests/r96/recursive_irregular.py "$PWD/build/r97/strict.so"
cc "${cflags[@]}" -c runtime/bigint53/r95_reference.c -o build/r97/r95-ref.o
cc "${cflags[@]}" -c runtime/bigint53/r94_reference.c -o build/r97/r94-ref.o
# R96's precise baseline source is shipped as r96_reference.c in this release.
cc "${cflags[@]}" -c runtime/bigint53/r96_reference.c -o build/r97/r96-ref.o
cc -shared -nostdlib -o build/r97/r96.so build/r97/r96-ref.o
cc -O3 -Iinclude benchmarks/r97/paired_gmp.c -ldl -lgmp -o build/r97/paired_gmp
build/r97/paired_gmp build/r97/r96.so build/r97/r97.so | tee docs/verification/r97/paired-gmp.csv
cc -O3 -Iinclude benchmarks/r97/compact_vs_mpn.c build/r97/r97-pinned.o -lgmp -o build/r97/compactbench
build/r97/compactbench | tee docs/verification/r97/compact-vs-mpn.csv
printf 'R97 development oracle PASS\n'
