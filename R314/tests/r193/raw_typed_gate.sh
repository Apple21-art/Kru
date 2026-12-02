#!/bin/sh
# Raw Machine type/shape validation, independent from the source parser.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
WIDE=${KRU_WIDE_BIN:-$ROOT/kru-wide180}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
n=0
for bad in 0 1 2; do
 case "$bad" in
  0) a=0; b=0;;
  1) a=1; b=0;;
  2) a=0; b=1;;
 esac
 as --64 --defsym BADTAG="$a" --defsym BADIMM="$b" \
  -o "$T/packet.o" "$ROOT/tests/r193/raw_machine_packet.S"
 objcopy --dump-section .rodata="$T/packet.wmach" "$T/packet.o"
 rm -f "$T/a.elf"
 if [ "$bad" -eq 0 ]; then
   "$WIDE" "$T/packet.wmach" "$T/a.elf"
   set +e
   "$T/a.elf"
   got=$?
   set -e
   [ "$got" -eq 91 ] || { echo "wrong raw packet return: $got" >&2; exit 1; }
 else
   if "$WIDE" "$T/packet.wmach" "$T/a.elf" >"$T/log" 2>&1; then
    echo "invalid raw Machine packet was accepted" >&2; exit 1
   fi
   [ ! -e "$T/a.elf" ] || { echo "invalid raw Machine packet published ELF" >&2; exit 1; }
 fi
 n=$((n+1))
done
printf 'R193 raw typed Machine: %s checks passed\n' "$n"
