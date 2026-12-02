#!/bin/sh
# R292 ABI-compatible source-to-Machine route; strict, no hidden backend fallback.
set -eu
[ "$#" -eq 2 ] || { echo 'usage: build_source.sh SOURCE.kru OUTPUT.elf' >&2; exit 2; }
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../../.." && pwd)
TOOL="$ROOT/tools/experimental/r292"
SOURCE=$1
OUTPUT=$2
[ -f "$SOURCE" ] || { echo 'source not found' >&2; exit 2; }
[ ! -e "$OUTPUT" ] && [ ! -L "$OUTPUT" ] || { echo 'output already exists' >&2; exit 17; }
DIR=$(dirname -- "$OUTPUT")
[ -d "$DIR" ] || { echo 'output directory missing' >&2; exit 2; }
GEN=$(cat "$TOOL/CURRENT")
printf '%s\n' "$GEN" | grep -Eq '^[a-f0-9]{24}$' || { echo 'invalid pinned generation' >&2; exit 74; }
PAIR="$TOOL/generations/$GEN"
[ -x "$PAIR/bridge" ] && [ -x "$PAIR/emitter" ] || { echo 'missing pinned generation' >&2; exit 74; }
TMP=$(mktemp -d "$DIR/.kru-r292.XXXXXXXX") || exit 74
cleanup() { rm -rf -- "$TMP"; }
trap cleanup EXIT HUP INT TERM
"$ROOT/kru" emit-ir32 "$SOURCE" "$TMP/input.ir32"
"$PAIR/bridge" < "$TMP/input.ir32" > "$TMP/checked.kcfg"
"$PAIR/emitter" < "$TMP/checked.kcfg" > "$TMP/output.elf"
[ -s "$TMP/output.elf" ] || { echo 'empty output' >&2; exit 74; }
chmod 700 "$TMP/output.elf"
ln "$TMP/output.elf" "$OUTPUT" || { echo 'publish failed' >&2; exit 74; }
echo "R292 ABI-compatible experimental ELF published: $OUTPUT (generation $GEN)"
