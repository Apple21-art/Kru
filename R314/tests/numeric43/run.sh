#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p build
scratch=$(mktemp -d build/.numeric43-test.XXXXXXXX)
trap 'rm -rf -- "$scratch"' EXIT
./kru numeric43-object "$scratch/lib.o"
as --64 -o "$scratch/numeric42_dev.o" runtime/numeric42/kru_numeric42.S
as --64 -o "$scratch/parallel43.o" runtime/numeric43/kru_numeric43_parallel.S
ld -r -o "$scratch/dev.o" "$scratch/numeric42_dev.o" "$scratch/parallel43.o"
# Local binutils versions may reorder ELF sections or FILE symbol metadata.
# Native R0/R2 object reconstruction stays pinned and byte-for-byte checked
# by `kru numeric43-object`; development assembly is checked by machine bytes,
# all alloc sections, symbols, and relocations independent of layout.
python3 tests/numeric43/compare_elf_relocatable.py "$scratch/lib.o" "$scratch/dev.o"
python3 tests/numeric43/test_elf_contract.py "$scratch/lib.o" "$scratch/dev.o"
if ! cmp -s "$scratch/dev.o" "$scratch/lib.o"; then
  echo 'R43: local assembler object layout differs; ELF contents verified' >&2
fi
ld -shared -z now -Bsymbolic -o build/libkru_numeric43.so "$scratch/dev.o"
python3 tests/numeric43/test_parallel.py
python3 tests/numeric43/test_worker_leaks.py
gcc -O2 -Wall -Wextra -Werror -Iinclude tests/numeric43/interop.c -Lbuild -lkru_numeric43 -Wl,-rpath,"$PWD/build" -o "$scratch/interop"
"$scratch/interop"
# Previous numerical object and streamer must remain bitwise reconstructible.
./kru numeric-test
printf 'R43 multicore native ISA / NumPy oracle / repeated worker join / leak & R42 regressions PASS\n'
