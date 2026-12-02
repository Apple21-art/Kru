#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p build
scratch=$(mktemp -d build/.numeric48-test.XXXXXXXX)
trap 'rm -rf -- "$scratch"' EXIT
./kru numeric48-object "$scratch/frozen.o"
as --64 -o "$scratch/numeric42.o" runtime/numeric42/kru_numeric42.S
as --64 -o "$scratch/numeric48.o" runtime/numeric48/kru_numeric48_parallel.S
ld -r -o "$scratch/development.o" "$scratch/numeric42.o" "$scratch/numeric48.o"
python3 tests/numeric43/compare_elf_relocatable.py "$scratch/frozen.o" "$scratch/development.o"
python3 tests/numeric43/test_elf_contract.py "$scratch/frozen.o" "$scratch/development.o"
ld -shared -z now -Bsymbolic -o build/libkru_numeric48.so "$scratch/frozen.o"
KRU_NUMERIC44_SO=build/libkru_numeric48.so python3 tests/numeric44/test_alias.py
KRU_NUMERIC44_SO=build/libkru_numeric48.so python3 tests/numeric44/test_views.py
python3 tests/numeric48/test_scaling_safety.py
KRU_NUMERIC_SO=build/libkru_numeric48.so python3 tests/numeric43/test_parallel.py
KRU_NUMERIC_SO=build/libkru_numeric48.so python3 tests/numeric43/test_worker_leaks.py
gcc -O2 -Wall -Wextra -Werror -Iinclude tests/numeric44/interop.c -Lbuild -lkru_numeric48 -Wl,-rpath,"$PWD/build" -o "$scratch/interop48"
"$scratch/interop48"
printf 'R48 SIMD broadcast + row splitting + leak checks PASS\n'
