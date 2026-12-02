#!/bin/sh
# Validate raw versioned wide string payloads; malformed packets reject without
# touching their destination. Development assembler only; Kru compiler native.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
as --64 -o "$T/packet.o" "$ROOT/tests/r187/string_packet.S"
objcopy -O binary -j .rodata "$T/packet.o" "$T/packet.wmach"
"$ROOT/kru" wide-build "$T/packet.wmach" "$T/out.elf" > "$T/log" 2>&1
set +e
"$T/out.elf" > "$T/out.txt"
result=$?
set -e
[ "$result" -eq 5 ] || { echo "FAIL raw literal exit: $result" >&2; exit 1; }
printf 'HELLO' > "$T/expected"
cmp "$T/expected" "$T/out.txt"
# Rejected mismatched string size, invalid reference offset, type witness.
for mutation in size offset type; do
  cp "$T/packet.wmach" "$T/bad.wmach"
  case "$mutation" in
    size)
      # corrupt one literal size byte (trailer length at file-size-9)
      bytes=$(wc -c < "$T/bad.wmach")
      printf '\006' | dd of="$T/bad.wmach" bs=1 seek=$((bytes-9)) conv=notrunc 2>/dev/null ;;
    offset)
      # first record's immediate field at 16+8+7
      printf '\006' | dd of="$T/bad.wmach" bs=1 seek=31 conv=notrunc 2>/dev/null ;;
    type)
      # type witness for the result, in nregs+tags segment
      bytes=$(wc -c < "$T/bad.wmach")
      printf '\003' | dd of="$T/bad.wmach" bs=1 seek=$((bytes-5-1-12-1-1)) conv=notrunc 2>/dev/null ;;
  esac
  cp "$T/out.elf" "$T/sentinel.elf"
  if "$ROOT/kru" wide-build "$T/bad.wmach" "$T/new.elf" >/dev/null 2>&1; then
    echo "FAIL accepted malformed $mutation Machine packet" >&2; exit 1
  fi
  [ ! -e "$T/new.elf" ] || { echo 'FAIL published malformed output' >&2; exit 1; }
done
printf 'R187 raw static-literal Machine: 4 checks passed\n'
