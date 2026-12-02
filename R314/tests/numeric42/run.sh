#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p build
scratch=$(mktemp -d build/.numeric42-test.XXXXXXXX)
trap 'rm -rf -- "$scratch"' EXIT
./kru numeric-object "$scratch/lib.o"
as --64 -o "$scratch/dev.o" runtime/numeric42/kru_numeric42.S
cmp "$scratch/dev.o" "$scratch/lib.o"
ld -shared -o build/libkru_numeric42.so "$scratch/dev.o"
./kru seed-build runtime/numeric42/kru_numeric42_cli.elf.hex "$scratch/cli-r0.elf" >/dev/null
./kru image-build runtime/numeric42/kru_numeric42_cli.bundle.hex "$scratch/cli-r2.elf" >/dev/null
cmp "$scratch/cli-r0.elf" "$scratch/cli-r2.elf"
verify=$(sha256sum "$scratch/cli-r2.elf" | cut -d' ' -f1)
[[ $verify == aa22e5742eb82b45edcc445fdf064fdd5f1a70dd41d211c0155081d51d679821 ]]
./kru native-bootstrap >/dev/null
python3 tests/numeric42/test_dispatch.py
python3 tests/numeric42/test_native.py
KRU_STREAM_BIN="$scratch/cli-r2.elf" python3 tests/numeric41/test_stream.py
KRU_NUMERIC_SO=build/libkru_numeric42.so python3 tests/numeric41/test_numeric.py
# Keep all existing R41 correctness coverage, including strided views and I/O boundaries.
bash tests/numeric41/run.sh
python3 - "$scratch" <<'PY'
from pathlib import Path
import struct,sys
p=Path(sys.argv[1]);(p/'a').write_bytes(struct.pack('<7d',1,2,3,4,5,6,7))
(p/'b').write_bytes(struct.pack('<7d',8,9,10,11,12,13,14))
PY
./kru numeric f64-add "$scratch/a" "$scratch/b" "$scratch/out"
python3 - "$scratch" <<'PY'
from pathlib import Path
import sys,struct
p=Path(sys.argv[1]); v=struct.unpack('<7d',(p/'out').read_bytes());assert v==(9.,11.,13.,15.,17.,19.,21.),v
PY
printf 'R42 SSE2/AVX2/AVX512 dispatch, memory ownership, R41 compatibility and stream tests passed\n'
