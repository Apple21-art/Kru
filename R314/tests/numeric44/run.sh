#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p build
scratch=$(mktemp -d build/.numeric44-test.XXXXXXXX)
trap 'rm -rf -- "$scratch"' EXIT
./kru numeric44-object "$scratch/reconstructed.o"
as --64 -o "$scratch/numeric42_dev.o" runtime/numeric42/kru_numeric42.S
as --64 -o "$scratch/parallel44.o" runtime/numeric44/kru_numeric44_parallel.S
ld -r -o "$scratch/dev.o" "$scratch/numeric42_dev.o" "$scratch/parallel44.o"
python3 tests/numeric43/compare_elf_relocatable.py "$scratch/reconstructed.o" "$scratch/dev.o"
python3 tests/numeric43/test_elf_contract.py "$scratch/reconstructed.o" "$scratch/dev.o"
ld -shared -z now -Bsymbolic -o build/libkru_numeric44.so "$scratch/dev.o"
python3 tests/numeric44/test_alias.py
python3 tests/numeric44/test_views.py
gcc -O2 -Wall -Wextra -Werror -Iinclude tests/numeric44/interop.c -Lbuild -lkru_numeric44 -Wl,-rpath,"$PWD/build" -o "$scratch/interop44"
"$scratch/interop44"
KRU_NUMERIC_SO=build/libkru_numeric44.so python3 tests/numeric43/test_parallel.py
KRU_NUMERIC_SO=build/libkru_numeric44.so python3 tests/numeric43/test_worker_leaks.py
# Full legacy numerical tests run using R43 and R42 binaries unchanged.
./kru numeric43-test
printf 'R44 checked native aliases and inherited multicore/numerical oracles PASS\n'
