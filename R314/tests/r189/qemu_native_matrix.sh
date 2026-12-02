#!/bin/sh
# Optional development verification: requires qemu-x86_64.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
if ! command -v qemu-x86_64 >/dev/null 2>&1; then
  echo 'SKIP: qemu-x86_64 unavailable (no cross-CPU claim)' >&2
  exit 77
fi
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
"$ROOT/kru" wide-build "$ROOT/tests/r189/indexed.kru" "$T/indexed.elf"
"$ROOT/kru" wide-build "$ROOT/tests/r189/float_ieee.kru" "$T/float.elf"
for cpu in qemu64 Nehalem Westmere Opteron_G3 Haswell; do
  for name in indexed float; do
    set +e
    qemu-x86_64 -cpu "$cpu" "$T/$name.elf" >/dev/null
    got=$?
    set -e
    case "$name" in indexed) want=122;; float) want=0;; esac
    [ "$got" -eq "$want" ] || { echo "FAIL $cpu/$name exit=$got" >&2; exit 1; }
  done
  echo "PASS emulated $cpu"
done
