#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
command -v as >/dev/null
command -v ld >/dev/null
as --64 -o "$ROOT/ssa286.o" "$ROOT/src/ssa_machine286.S"
ld -s -pie --no-dynamic-linker --build-id=none -z noexecstack -o "$ROOT/kru-ssa-machine-r286" "$ROOT/ssa286.o"
rm -f "$ROOT/ssa286.o"
