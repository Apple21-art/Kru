#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")/../.."
mkdir -p build
scratch=$(mktemp -d build/.math50-test.XXXXXXXX)
trap 'rm -rf -- "$scratch"' EXIT
./kru native-bootstrap >/dev/null
./kru math50-object "$scratch/libkru_mp50.o"
printf '%s  %s\n' 'cebb6357e40d5289e21daf682435e18ab42525ae71791b8bbf55790e50070aa5' "$scratch/libkru_mp50.o" | sha256sum -c -
if nm -u "$scratch/libkru_mp50.o" | grep .; then echo 'R50 unexpected external dependencies' >&2; exit 4; fi
# Development-only independent oracle; normal math50-object never uses host tools.
cc -shared -nostdlib -o "$scratch/libkru_mp50.so" "$scratch/libkru_mp50.o"
python3 tests/math50/oracle.py "$scratch/libkru_mp50.so"
python3 tests/math50/million_bits.py "$scratch/libkru_mp50.so"
cc -std=c11 -O2 -Wall -Wextra -Werror -Iinclude tests/math50/interop.c -L"$scratch" -lkru_mp50 -Wl,-rpath,"$PWD/$scratch" -o "$scratch/interop"
cc -std=c11 -O2 -frounding-math -Wall -Wextra -Werror -Iinclude tests/math50/float80.c -L"$scratch" -lkru_mp50 -lm -Wl,-rpath,"$PWD/$scratch" -o "$scratch/f80oracle"
"$scratch/f80oracle"
"$scratch/interop"
printf 'R50 PASS: exact multiprecision and freestanding ABI validated\n'
