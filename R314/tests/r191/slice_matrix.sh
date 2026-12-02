#!/bin/sh
# Independent bounded overlap matrix for native slices/copy; POSIX shell oracle.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
WIDE=${KRU_WIDE_BIN:-$ROOT/kru-wide180}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
base='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
printf %s "$base" >"$T/input"
[ "$(wc -c < "$T/input")" -eq 64 ]
N=0
for src in 0 1 3 8 16 31 44 60; do
  for dst in 0 1 2 8 17 40 59; do
    for count in 0 1 3 8; do
      [ $((src+count)) -le 64 ] || continue
      [ $((dst+count)) -le 64 ] || continue
      cat >"$T/a.kru" <<KRU
fn main()->i32 {
 let a:buffer=buf(64);
 let nr:i32=readbuf(a,64);
 if nr!=64 {ret 2;}
 let x:buffer=subbuf(a,$src,$count);
 let y:buffer=subbuf(a,$dst,$count);
 let nc:i32=copybuf(y,x,$count);
 if nc!=$count {ret 3;}
 let nw:i32=writebuf(a,64);
 if nw!=64 {ret 4;}
 ret 0;
}
KRU
      "$WIDE" "$T/a.kru" "$T/a.elf" >/dev/null 2>"$T/err" || { cat "$T/err" >&2; exit 1; }
      "$T/a.elf" <"$T/input" >"$T/out" || exit 1
      # Make expected from the immutable original, not from mutated output.
      : >"$T/expected"
      if [ "$dst" -gt 0 ]; then dd if="$T/input" bs=1 count="$dst" status=none >>"$T/expected"; fi
      if [ "$count" -gt 0 ]; then dd if="$T/input" bs=1 skip="$src" count="$count" status=none >>"$T/expected"; fi
      if [ $((dst+count)) -lt 64 ]; then dd if="$T/input" bs=1 skip="$((dst+count))" count="$((64-dst-count))" status=none >>"$T/expected"; fi
      cmp "$T/out" "$T/expected" || { echo "bad overlap src=$src dst=$dst count=$count" >&2; exit 1; }
      rm -f "$T/a.elf"
      N=$((N+1))
    done
  done
done
printf 'R191 independently checked overlapping slice matrix: %s cases passed\n' "$N"
