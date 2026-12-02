#!/bin/sh
# R291: dual-read native compiler tools published as ONE immutable generation.
# No installed production binary, backend pin, or R289 tool is modified.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../../.." && pwd)
TOOL="$ROOT/tools/experimental/r291"
for cmd in as ld flock sha256sum mktemp mv chmod grep; do command -v "$cmd" >/dev/null; done
exec 9>"$ROOT/.kru-build.lock"
flock -n 9 || { echo 'R291 rebuild refused: active compiler writer' >&2; exit 75; }
mkdir -p "$TOOL/generations"
TMP=$(mktemp -d "$TOOL/generations/.candidate.XXXXXXXX") || exit 74
cleanup() { rm -rf -- "$TMP"; }
trap cleanup EXIT HUP INT TERM
as --64 -o "$TMP/bridge.o" "$TOOL/ir32_machine291.S"
as --64 -o "$TMP/emitter.o" "$TOOL/ssa_machine291.S"
ld -s -pie --no-dynamic-linker --build-id=none -z noexecstack -o "$TMP/bridge" "$TMP/bridge.o"
ld -s -pie --no-dynamic-linker --build-id=none -z noexecstack -o "$TMP/emitter" "$TMP/emitter.o"
chmod 755 "$TMP/bridge" "$TMP/emitter"
# Stop-ship: the SAME emitted ELF must execute two real input reads, in
# lexical order, and select both branches (including EOF) correctly.
"$ROOT/kru" emit-ir32 "$ROOT/tests/r291/dual_compare.kru" "$TMP/dual.ir32"
"$TMP/bridge" < "$TMP/dual.ir32" > "$TMP/dual.kcfg"
[ "$(od -An -tu4 -j8 -N4 "$TMP/dual.kcfg" | tr -d '[:space:]')" = 4 ]
"$TMP/emitter" < "$TMP/dual.kcfg" > "$TMP/dual.elf"
chmod 700 "$TMP/dual.elf"
V=$(printf '\003\002' | "$TMP/dual.elf" | od -An -tu8 | tr -d '[:space:]')
[ "$V" = 7 ] || { echo 'R291 dual-read true failure' >&2; exit 1; }
V=$(printf '\002\003' | "$TMP/dual.elf" | od -An -tu8 | tr -d '[:space:]')
[ "$V" = 10 ] || { echo 'R291 dual-read false failure' >&2; exit 1; }
V=$(printf '\001' | "$TMP/dual.elf" | od -An -tu8 | tr -d '[:space:]')
[ "$V" = 7 ] || { echo 'R291 second-read EOF failure' >&2; exit 1; }
# Stop-ship: the SAME emitted ELF must execute both original R290 outcomes.
"$ROOT/kru" emit-ir32 "$ROOT/tests/r290/runtime_gt.kru" "$TMP/input.ir32"
"$TMP/bridge" < "$TMP/input.ir32" > "$TMP/verified.kcfg"
"$TMP/emitter" < "$TMP/verified.kcfg" > "$TMP/generated.elf"
chmod 700 "$TMP/generated.elf"
V=$(printf '\000' | "$TMP/generated.elf" | od -An -tu8 | tr -d '[:space:]')
[ "$V" = 10 ] || { echo 'R291 false-branch smoke failure' >&2; exit 1; }
V=$(printf '\001' | "$TMP/generated.elf" | od -An -tu8 | tr -d '[:space:]')
[ "$V" = 7 ] || { echo 'R291 true-branch smoke failure' >&2; exit 1; }
V=$("$TMP/generated.elf" < /dev/null | od -An -tu8 | tr -d '[:space:]')
[ "$V" = 10 ] || { echo 'R291 EOF smoke failure' >&2; exit 1; }
# Retain the old v2 packet and ELF bytes, not merely their exit result.
"$ROOT/kru" emit-ir32 "$ROOT/tests/r289/branch_true.kru" "$TMP/v2.ir32"
"$ROOT/tools/experimental/r289/kru-ir32-machine-r289" < "$TMP/v2.ir32" > "$TMP/reference.kcfg"
"$TMP/bridge" < "$TMP/v2.ir32" > "$TMP/retained.kcfg"
cmp "$TMP/reference.kcfg" "$TMP/retained.kcfg"
"$ROOT/tools/experimental/r289/kru-ssa-machine-r289" < "$TMP/reference.kcfg" > "$TMP/reference.elf"
"$TMP/emitter" < "$TMP/retained.kcfg" > "$TMP/retained.elf"
cmp "$TMP/reference.elf" "$TMP/retained.elf"
# Preserve R290's v3 wire and ELF bytes for the original one-read source.
"$ROOT/tools/experimental/r290/generations/$(cat "$ROOT/tools/experimental/r290/CURRENT")/bridge" < "$TMP/input.ir32" > "$TMP/v3reference.kcfg"
cmp "$TMP/v3reference.kcfg" "$TMP/verified.kcfg"
"$ROOT/tools/experimental/r290/generations/$(cat "$ROOT/tools/experimental/r290/CURRENT")/emitter" < "$TMP/v3reference.kcfg" > "$TMP/v3reference.elf"
cmp "$TMP/v3reference.elf" "$TMP/generated.elf"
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
echo "R291 native runtime-CFG generation published: $H"
