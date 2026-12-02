#!/bin/sh
# QEMU user-mode runs the *same statically linked assembly test* under older
# and newer emulated CPU feature masks, including scalar and AVX fallbacks.
# Never report an unexecuted matrix as a pass.
set -eu
QEMU=${QEMU_X86_64:-qemu-x86_64}
if ! command -v "$QEMU" >/dev/null 2>&1; then
  echo 'SKIP: qemu-x86_64 unavailable; no emulated CPU matrix was run' >&2
  exit 77
fi
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
as --64 -o "$T/core181.o" "$ROOT/runtime/core181/core181.S"
as --64 -o "$T/test.o" "$ROOT/tests/r181/core181_native_test.S"
ld -z noexecstack -o "$T/test" "$T/test.o" "$T/core181.o"
for model in qemu64 Conroe Opteron_G1 Opteron_G3 Westmere SandyBridge Haswell EPYC; do
  if ! "$QEMU" -cpu "$model" "$T/test"; then
    echo "FAIL: QEMU CPU model $model did not pass native dispatch" >&2
    exit 1
  fi
  echo "PASS QEMU model $model"
done
printf 'PASS: all selected QEMU CPU models\n'
