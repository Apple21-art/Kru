#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p build
scratch=$(mktemp -d build/.numeric41-test.XXXXXXXX)
trap 'rm -rf -- "$scratch"' EXIT
./kru numeric41-object "$scratch/lib.o"
# Only the development test builds a shared ELF for the NumPy/ctypes oracle.
# This is not a dependency of normal Kru source/native numeric commands.
as --64 -o "$scratch/dev.o" runtime/numeric41/kru_numeric41.S
cmp "$scratch/dev.o" "$scratch/lib.o"
ld -shared -o build/libkru_numeric41.so "$scratch/dev.o"
./kru seed-build runtime/numeric41/kru_numeric41_cli.elf.hex build/kru_numeric41_cli.elf >/dev/null
./kru image-build runtime/numeric41/kru_numeric41_cli.bundle.hex "$scratch/cli-r2.elf" >/dev/null
cmp build/kru_numeric41_cli.elf "$scratch/cli-r2.elf"
./kru native-bootstrap >/dev/null
python3 tests/numeric41/test_numeric.py
python3 tests/numeric41/test_stream.py
python3 - "$scratch" <<'PY'
import pathlib,sys,struct
p=pathlib.Path(sys.argv[1]);(p/'a').write_bytes(struct.pack('<4d',1.,2.,3.,4.));(p/'b').write_bytes(struct.pack('<4d',5.,6.,7.,8.))
PY
./kru numeric41 f64-add "$scratch/a" "$scratch/b" "$scratch/out"
python3 - "$scratch/out" <<'PY'
import pathlib,struct,sys
p=pathlib.Path(sys.argv[1]);assert struct.unpack('<4d',p.read_bytes())==(6.,8.,10.,12.)
PY
printf 'R41 numeric source, kernel and streaming tests passed\n'
