#!/bin/sh
# Experimental transaction: Kru source -> native verified IR32 -> native
# SSA Machine packet -> native x86-64 ELF. Existing output never overwritten.
# Shell orchestrates native executables; no Python/C/LLVM runtime involved.
set -eu
[ "$#" -eq 2 ] || { echo 'usage: build_source.sh SOURCE.kru OUTPUT.elf' >&2; exit 2; }
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../../.." && pwd)
SOURCE=$1
OUTPUT=$2
[ -f "$SOURCE" ] || { echo 'source file not found' >&2; exit 2; }
[ ! -e "$OUTPUT" ] && [ ! -L "$OUTPUT" ] || {
  echo 'output already exists; refusing overwrite' >&2; exit 17;
}
OUTDIR=$(dirname -- "$OUTPUT")
[ -d "$OUTDIR" ] || { echo 'output directory not found' >&2; exit 2; }
TMP=$(mktemp -d "$OUTDIR/.kru-r288.XXXXXXXX") || exit 74
cleanup() { rm -rf -- "$TMP"; }
trap cleanup EXIT HUP INT TERM
"$ROOT/kru" emit-ir32 "$SOURCE" "$TMP/input.ir32"
"$ROOT/tools/experimental/r288/kru-ir32-machine-r288" \
  < "$TMP/input.ir32" > "$TMP/verified.kcfg"
"$ROOT/tools/experimental/r287/kru-ssa-machine-r287" \
  < "$TMP/verified.kcfg" > "$TMP/output.elf"
[ -s "$TMP/output.elf" ] || { echo 'no ELF produced' >&2; exit 74; }
chmod 700 "$TMP/output.elf"
# POSIX hard-link creation is atomic and fails if OUTPUT has appeared.
ln "$TMP/output.elf" "$OUTPUT" || {
  echo 'cannot publish ELF (existing path or filesystem error)' >&2; exit 74;
}
echo "R288 experimental ELF published: $OUTPUT"
