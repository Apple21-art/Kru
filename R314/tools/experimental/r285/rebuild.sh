#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
command -v as >/dev/null
command -v ld >/dev/null
as --64 -o "$ROOT/ssa285.o" "$ROOT/src/ssa_machine285.S"
ld -s -pie --no-dynamic-linker --build-id=none -z noexecstack -o "$ROOT/kru-ssa-machine-r285" "$ROOT/ssa285.o"
rm -f "$ROOT/ssa285.o"
