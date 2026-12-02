#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
cd "$root"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
for fault in R228_NEGATIVE_TARGET_TEST R228_NEGATIVE_MEMORY_TEST; do
  as --64 -I "$root" --defsym "$fault=1" -o "$tmp/fault.o" compiler/machine/wide179.S
  ld -s -pie --no-dynamic-linker --build-id=none -z noexecstack -o "$tmp/compiler" "$tmp/fault.o"
  if "$tmp/compiler" tests/r228/memory_order.kru "$tmp/rejected" --ssa-cfg >"$tmp/log" 2>&1; then
    echo "R228 accepted deliberate corruption: $fault" >&2
    exit 1
  fi
  [ ! -e "$tmp/rejected" ]
done
as --64 -I "$root" --defsym R228_PARALLEL_COPY_TEST=1 -o "$tmp/copy.o" compiler/machine/wide179.S
ld -s -pie --no-dynamic-linker --build-id=none -z noexecstack -o "$tmp/copy-test" "$tmp/copy.o"
"$tmp/copy-test" tests/r228/loop_rotate.kru "$tmp/verified" --ssa-cfg
printf 'R228 target corruption, memory-token corruption and cyclic parallel-copy tests passed\n'
