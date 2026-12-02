#!/usr/bin/env bash
# Optional C/Python development test; never used by the production Kru CLI.
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p build/r96 docs/verification/r96
cflags=(-O3 -march=x86-64 -mtune=generic -fno-stack-protector -ffreestanding -fno-builtin -fno-asynchronous-unwind-tables -fno-unwind-tables -fno-ident -fPIC)
cc "${cflags[@]}" -c runtime/bigint53/r95_reference.c -o build/r96/r95-baseline.o
cc "${cflags[@]}" -c runtime/bigint53/kru_bigint53.c -o build/r96/r96-development.o
./kru runtime object bigint53 build/r96/r96-pinned.o
cmp build/r96/r96-development.o build/r96/r96-pinned.o
cc -shared -nostdlib -o build/r96/r95-pinned.so build/r96/r95-baseline.o
cc -shared -nostdlib -o build/r96/libkru_bigint53.so build/r96/r96-pinned.o
# Force the recursive path and return any internal errors rather than allowing
# the compatibility fallback to hide incorrect recursive operations.
cc -O2 -fPIC -DKRU_BZ_STRICT -fno-stack-protector -ffreestanding -fno-builtin -c runtime/bigint53/kru_bigint53.c -o build/r96/strict.o
cc -shared -nostdlib -o build/r96/strict.so build/r96/strict.o
python3 tests/r96/oracle.py | tee docs/verification/r96/oracle-output.json
python3 tests/r96/recursive_power2.py "$PWD/build/r96/strict.so"
python3 tests/r96/recursive_irregular.py "$PWD/build/r96/strict.so"
python3 benchmarks/r96/division_latency.py "$PWD/build/r96/r95-pinned.so" "$PWD/build/r96/libkru_bigint53.so" | tee docs/verification/r96/division-latency.txt
printf 'R96 PASS: reference parity, strict recursive tests, pinned object and paired benchmark\n'
# Optional sanitizer pass: development dependency, never a production build.
if cc -O1 -g -fsanitize=address,undefined -fno-omit-frame-pointer -Iinclude \
   tests/r96/sanitized.c runtime/bigint53/kru_bigint53.c -o build/r96/sanitized;then
 ASAN_OPTIONS=detect_leaks=1 build/r96/sanitized
fi
