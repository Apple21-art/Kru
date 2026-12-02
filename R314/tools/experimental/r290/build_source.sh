#!/bin/sh
# Native source -> IR32 -> strict KCFG2/3 -> runtime-dependent x86-64 ELF.
# A single immutable generation is pinned for this entire invocation.
set -eu
[ "$#" -eq 2 ] || { echo 'usage: build_source.sh SOURCE.kru OUTPUT.elf' >&2; exit 2; }
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../../.." && pwd)
TOOL="$ROOT/tools/experimental/r290"
SOURCE=$1
OUTPUT=$2
[ -f "$SOURCE" ] || { echo 'source not found' >&2; exit 2; }
[ ! -e "$OUTPUT" ] && [ ! -L "$OUTPUT" ] || { echo 'output already exists' >&2; exit 17; }
DIR=$(dirname -- "$OUTPUT")
[ -d "$DIR" ] || { echo 'output directory missing' >&2; exit 2; }
GEN=$(cat "$TOOL/CURRENT")
printf '%s\n' "$GEN" | grep -Eq '^[a-f0-9]{24}$' || { echo 'invalid generation pointer' >&2; exit 74; }
PAIR="$TOOL/generations/$GEN"
[ -x "$PAIR/bridge" ] && [ -x "$PAIR/emitter" ] || { echo 'unavailable generation' >&2; exit 74; }
TMP=$(mktemp -d "$DIR/.kru-r290.XXXXXXXX") || exit 74
cleanup() { rm -rf -- "$TMP"; }
trap cleanup EXIT HUP INT TERM
"$ROOT/kru" emit-ir32 "$SOURCE" "$TMP/input.ir32"
"$PAIR/bridge" < "$TMP/input.ir32" > "$TMP/checked.kcfg"
"$PAIR/emitter" < "$TMP/checked.kcfg" > "$TMP/program.elf"
[ -s "$TMP/program.elf" ] || { echo 'empty ELF' >&2; exit 74; }
chmod 700 "$TMP/program.elf"
ln "$TMP/program.elf" "$OUTPUT" || { echo 'atomic publication failed' >&2; exit 74; }
echo "R290 experimental ELF published: $OUTPUT (generation $GEN)"
