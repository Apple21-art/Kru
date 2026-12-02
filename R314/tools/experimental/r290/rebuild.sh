#!/bin/sh
# R290: two native compiler tools published as ONE immutable generation.
# No installed production binary, backend pin, or R289 tool is modified.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../../.." && pwd)
TOOL="$ROOT/tools/experimental/r290"
for cmd in as ld flock sha256sum mktemp mv chmod grep; do command -v "$cmd" >/dev/null; done
exec 9>"$ROOT/.kru-build.lock"
flock -n 9 || { echo 'R290 rebuild refused: active compiler writer' >&2; exit 75; }
mkdir -p "$TOOL/generations"
TMP=$(mktemp -d "$TOOL/generations/.candidate.XXXXXXXX") || exit 74
cleanup() { rm -rf -- "$TMP"; }
trap cleanup EXIT HUP INT TERM
as --64 -o "$TMP/bridge.o" "$TOOL/ir32_machine290.S"
as --64 -o "$TMP/emitter.o" "$TOOL/ssa_machine290.S"
ld -s -pie --no-dynamic-linker --build-id=none -z noexecstack -o "$TMP/bridge" "$TMP/bridge.o"
ld -s -pie --no-dynamic-linker --build-id=none -z noexecstack -o "$TMP/emitter" "$TMP/emitter.o"
chmod 755 "$TMP/bridge" "$TMP/emitter"
# Stop-ship: the SAME emitted ELF must execute both runtime branch choices.
"$ROOT/kru" emit-ir32 "$ROOT/tests/r290/runtime_gt.kru" "$TMP/input.ir32"
"$TMP/bridge" < "$TMP/input.ir32" > "$TMP/verified.kcfg"
"$TMP/emitter" < "$TMP/verified.kcfg" > "$TMP/generated.elf"
chmod 700 "$TMP/generated.elf"
V=$(printf '\000' | "$TMP/generated.elf" | od -An -tu8 | tr -d '[:space:]')
[ "$V" = 10 ] || { echo 'R290 false-branch smoke failure' >&2; exit 1; }
V=$(printf '\001' | "$TMP/generated.elf" | od -An -tu8 | tr -d '[:space:]')
[ "$V" = 7 ] || { echo 'R290 true-branch smoke failure' >&2; exit 1; }
V=$("$TMP/generated.elf" < /dev/null | od -An -tu8 | tr -d '[:space:]')
[ "$V" = 10 ] || { echo 'R290 EOF smoke failure' >&2; exit 1; }
# Retain the old v2 packet and ELF bytes, not merely their exit result.
"$ROOT/kru" emit-ir32 "$ROOT/tests/r289/branch_true.kru" "$TMP/v2.ir32"
"$ROOT/tools/experimental/r289/kru-ir32-machine-r289" < "$TMP/v2.ir32" > "$TMP/reference.kcfg"
"$TMP/bridge" < "$TMP/v2.ir32" > "$TMP/retained.kcfg"
cmp "$TMP/reference.kcfg" "$TMP/retained.kcfg"
"$ROOT/tools/experimental/r289/kru-ssa-machine-r289" < "$TMP/reference.kcfg" > "$TMP/reference.elf"
"$TMP/emitter" < "$TMP/retained.kcfg" > "$TMP/retained.elf"
cmp "$TMP/reference.elf" "$TMP/retained.elf"
# Publish one immutable generation after both tools have passed the gate.
H=$( (sha256sum "$TMP/bridge" "$TMP/emitter" | cut -d' ' -f1) | sha256sum | cut -c1-24)
FINAL="$TOOL/generations/$H"
if [ -e "$FINAL" ]; then
    cmp "$TMP/bridge" "$FINAL/bridge"
    cmp "$TMP/emitter" "$FINAL/emitter"
else
    mkdir "$TMP/published"
    cp "$TMP/bridge" "$TMP/emitter" "$TMP/published/"
    mv -T "$TMP/published" "$FINAL"
fi
printf '%s\n' "$H" > "$TMP/CURRENT"
mv -f -T "$TMP/CURRENT" "$TOOL/CURRENT"
echo "R290 native runtime-CFG generation published: $H"
