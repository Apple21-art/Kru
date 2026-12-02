#!/bin/sh
# R180 assembly-only CLI originator. The pinned compiler source is already
# self-contained, so no script language/code generator is used by the compiler.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$ROOT"
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
as --64 -I "$ROOT" -o "$T/driver.o" compiler/native_driver/driver75.S
ld -z noexecstack -nostdlib -o "$T/kru" "$T/driver.o"
strip -s "$T/kru"
install -m 755 "$T/kru" kru
pins=$(sha256sum kru | cut -d ' ' -f 1)
text="native75_digest=$pins"
i=0
while [ "$i" -lt 8 ]; do
  dd if=kru of="$T/chunk" bs=32768 skip="$i" count=1 2>/dev/null
  [ -s "$T/chunk" ] || break
  path="compiler/native_driver/driver75.part$i.hex"
  {
    echo '# Kru R75 native CLI seed chunk'
    od -An -tx1 -v -w32 "$T/chunk" | sed 's/^ *//'
  } > "$path"
  digest=$(sha256sum "$path" | cut -d ' ' -f 1)
  text="$text
native75_part${i}_digest=$digest"
  i=$((i+1))
done
printf '%s\n' "$text" > compiler/native_driver/pins.sh
cp compiler/native_driver/pins.sh compiler/native_driver/native165.pins
for p in compiler/native_driver/driver75.part*.hex; do
  [ -f "$p" ] || continue
  stem=${p##*part}; n=${stem%.hex}
  if [ "$n" -ge "$i" ]; then rm "$p"; fi
done
printf 'R180 native CLI: %s bytes; %s seed parts; sha256 %s\n' "$(wc -c < kru)" "$i" "$pins"
