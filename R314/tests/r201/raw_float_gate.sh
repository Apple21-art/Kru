#!/bin/sh
# Malformed typed Machine IR must never result in an executable artifact.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
WIDE=${KRU_R201_BIN:-"$ROOT/kru-wide180"}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
n=0
for bad in 0 1 2 3 4 5; do
 as --64 --defsym BADCASE="$bad" -o "$T/p.o" "$ROOT/tests/r201/raw_float_packet.S"
 objcopy --dump-section .rodata="$T/p.wmach" "$T/p.o"
 rm -f "$T/p.elf"
 if [ "$bad" -eq 0 ]; then
  "$WIDE" "$T/p.wmach" "$T/p.elf" >/dev/null
  set +e; "$T/p.elf"; got=$?; set -e
  [ "$got" -eq 42 ] || { echo "R201 raw float: wrong success code $got" >&2; exit 1; }
 else
  if "$WIDE" "$T/p.wmach" "$T/p.elf" >/dev/null 2>&1; then
    echo "R201 raw float: accepted malformed packet $bad" >&2; exit 1
  fi
  [ ! -e "$T/p.elf" ] || { echo "R201 raw float: published invalid output" >&2; exit 1; }
 fi
 n=$((n+1))
done
printf 'R201 raw Machine typed conversion: %s checks passed\n' "$n"
