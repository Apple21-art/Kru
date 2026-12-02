#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p build
scratch=$(mktemp -d build/.r49-verify.XXXXXXXX)
trap 'rm -rf -- "$scratch"' EXIT
./kru native-bootstrap >/dev/null
./kru numeric49-object "$scratch/libkru_lowp49.o"
printf '%s  %s\n' '5027b5306ad4dfda749e97e4c58caff4c154cdcb20bed51341d28559fa60f0e6' "$scratch/libkru_lowp49.o" | sha256sum -c -
# Development compiler/loader is used ONLY by this oracle runner, not Kru.
cc -shared -nostdlib -o "$scratch/libkru_lowp49.so" "$scratch/libkru_lowp49.o"
python3 tests/numeric49/oracle.py "$scratch/libkru_lowp49.so"
python3 tests/numeric49/edges.py "$scratch/libkru_lowp49.so"
cc -std=c11 -O2 -Wall -Wextra -Werror -Iinclude tests/numeric49/interop.c -L"$scratch" -lkru_lowp49 -Wl,-rpath,"$PWD/$scratch" -o "$scratch/interop49"
"$scratch/interop49"
printf 'R49 PASS: native image equality, reference formats, guard checks\n'
