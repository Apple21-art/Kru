#!/usr/bin/env bash
# Optional development/reference runner. Host cc/Python are NOT needed for ./kru.
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p build/r95
cflags=(-O3 -march=x86-64 -mtune=generic -fno-stack-protector -ffreestanding -fno-builtin -fno-asynchronous-unwind-tables -fno-unwind-tables -fno-ident -fPIC)
cc "${cflags[@]}" -c runtime/bigint53/r94_reference.c -o build/r95/r94-baseline.o
cc "${cflags[@]}" -c runtime/bigint53/kru_bigint53.c -o build/r95/r95-development.o
# The released native object is independently reconstructed from pinned R0/R2 images.
./kru runtime object bigint53 build/r95/r95-pinned.o
cmp build/r95/r95-development.o build/r95/r95-pinned.o
cc -shared -nostdlib -o build/r95/r94-baseline.so build/r95/r94-baseline.o
cc -shared -nostdlib -o build/r95/bigint53.so build/r95/r95-pinned.o
python3 tests/r95/oracle.py
python3 tests/r95/affine_oracle.py
python3 benchmarks/r95/affine_compare.py
