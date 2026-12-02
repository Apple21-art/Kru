#!/bin/sh
# Release-only native byte-for-byte image receipts; never called by kru builds.
set -eu
cd "$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)"
input=kru
outprefix=compiler/native_driver/driver75
pinfile=compiler/native_driver/pins.sh
digest=$(sha256sum "$input" | awk '{print $1}')
printf 'native75_digest=%s\n' "$digest" > "$pinfile"
i=0
while :; do
  chunk=$(mktemp)
  dd if="$input" of="$chunk" bs=32768 skip="$i" count=1 2>/dev/null
  if [ ! -s "$chunk" ]; then rm "$chunk"; break; fi
  outfile="$outprefix.part$i.hex"
  { printf '# Kru native reproducible seed chunk\n'; od -An -v -t x1 -w32 "$chunk" | sed -e 's/^ *//' -e 's/ *$//'; } > "$outfile"
  sha=$(sha256sum "$outfile" | awk '{print $1}')
  printf 'native75_part%s_digest=%s\n' "$i" "$sha" >> "$pinfile"
  rm "$chunk"
  i=$((i+1))
done
j=$i
while [ "$j" -lt 4 ]; do rm -f "$outprefix.part$j.hex"; j=$((j+1)); done
cp "$pinfile" compiler/native_driver/native165.pins
