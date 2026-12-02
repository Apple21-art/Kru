#!/bin/sh
# Developer-only publication of experimental R289 compiler tools.
# Both tools keep KCFG284! v2 wire compatibility with R287.
# The selected production generation and installed backend SHA pin are never changed.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../../.." && pwd)
for cmd in as ld flock od tr; do command -v "$cmd" >/dev/null; done
exec 9>"$ROOT/.kru-build.lock"
flock -n 9 || { echo 'R289 rebuild refused: compiler tree has an active writer' >&2; exit 75; }
TMP=$(mktemp -d "$ROOT/tools/experimental/r289/.build.XXXXXX") || exit 74
trap 'rm -rf -- "$TMP"' EXIT HUP INT TERM
as --64 -o "$TMP/bridge.o" "$ROOT/tools/experimental/r289/ir32_machine289.S"
as --64 -o "$TMP/emitter.o" "$ROOT/tools/experimental/r289/ssa_machine289.S"
ld -s -pie --no-dynamic-linker --build-id=none -z noexecstack -o "$TMP/kru-ir32-machine-r289" "$TMP/bridge.o"
ld -s -pie --no-dynamic-linker --build-id=none -z noexecstack -o "$TMP/kru-ssa-machine-r289" "$TMP/emitter.o"
chmod 755 "$TMP/kru-ir32-machine-r289" "$TMP/kru-ssa-machine-r289"
# Stop-ship: complete source→Machine→ELF execution for both branch directions.
for CASE in branch_true:7 branch_false:10; do
    NAME=${CASE%:*}; EXPECT=${CASE#*:}
    "$ROOT/kru" emit-ir32 "$ROOT/tests/r289/$NAME.kru" "$TMP/$NAME.ir"
    "$TMP/kru-ir32-machine-r289" < "$TMP/$NAME.ir" > "$TMP/$NAME.kcfg"
    "$TMP/kru-ssa-machine-r289" < "$TMP/$NAME.kcfg" > "$TMP/$NAME.elf"
    chmod 700 "$TMP/$NAME.elf"
    RESULT=$("$TMP/$NAME.elf" | od -An -tu8 | tr -d '[:space:]')
    [ "$RESULT" = "$EXPECT" ] || { echo "R289 smoke failed: $NAME" >&2; exit 1; }
done
# Each independent v2-compatible tool is installed by an atomic rename.
# Not a cross-tool atomic generation switch; mixed versions share exact v2 protocol.
mv -f -- "$TMP/kru-ir32-machine-r289" "$ROOT/tools/experimental/r289/kru-ir32-machine-r289"
mv -f -- "$TMP/kru-ssa-machine-r289" "$ROOT/tools/experimental/r289/kru-ssa-machine-r289"
echo 'R289 native source CFG + compact ELF tools rebuilt; true/false gates passed'
