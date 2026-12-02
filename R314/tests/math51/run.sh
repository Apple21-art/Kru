#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p build
scratch=$(mktemp -d build/.math51-test.XXXXXXXX)
trap 'rm -rf -- "$scratch"' EXIT
./kru native-bootstrap >/dev/null
./kru math51-object "$scratch/libkru_mp51.o"
[[ $(sha256sum "$scratch/libkru_mp51.o" | cut -d' ' -f1) == 852dbfd92cd3cded7f537c9bd2e1ff69329519b4304c519cf805eff3761faba8 ]]
[[ -z $(nm -u "$scratch/libkru_mp51.o") ]]
[[ $(readelf -SW "$scratch/libkru_mp51.o" | grep -c '.note.GNU-stack') -eq 1 ]]
cc -shared -nostdlib -o "$scratch/libkru_mp51.so" "$scratch/libkru_mp51.o"
python3 tests/math51/oracle.py "$scratch/libkru_mp51.so"
python3 tests/math51/million_bits.py "$scratch/libkru_mp51.so"
cc -std=c11 -O2 -Wall -Wextra -Werror -Iinclude tests/math51/interop.c -L"$scratch" -lkru_mp51 -Wl,-rpath,"$PWD/$scratch" -o "$scratch/interop"
"$scratch/interop"
if [[ -z ${KRU_MATH51_SKIP_BENCH:-} ]] && python3 -c "import ctypes;ctypes.CDLL('libgmp.so.10')" 2>/dev/null; then
 ./kru math50-object "$scratch/libkru_mp50.o"
 cc -shared -nostdlib -o "$scratch/libkru_mp50.so" "$scratch/libkru_mp50.o"
 python3 tests/math51/bench.py "$scratch/libkru_mp50.so" "$scratch/libkru_mp51.so" "$scratch/bench.json"
fi
printf 'R51 PASS: exact products, million-bit data, no imports, deterministic image\n'
