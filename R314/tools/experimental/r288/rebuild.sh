#!/bin/sh
# Rebuild the standalone R288 source-IR32->Machine SSA converter only.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../../.." && pwd)
cd "$ROOT"
command -v as >/dev/null
command -v ld >/dev/null
as --64 -o tools/experimental/r288/ir32_machine288.o \
   tools/experimental/r288/ir32_machine288.S
ld -s -pie --no-dynamic-linker --build-id=none -z noexecstack \
   -o tools/experimental/r288/kru-ir32-machine-r288 \
   tools/experimental/r288/ir32_machine288.o
printf 'Rebuilt R288 native source-derived Machine-SSA bridge\n'
