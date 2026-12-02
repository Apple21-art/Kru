#!/bin/sh
# R292: one immutable, build-locked native generation; never mutate R291 or production.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../../.." && pwd)
TOOL="$ROOT/tools/experimental/r292"
for cmd in as ld flock sha256sum mktemp mv chmod grep cmp; do command -v "$cmd" >/dev/null; done
exec 9>"$ROOT/.kru-build.lock"
flock -n 9 || { echo 'R292 rebuild refused: another compiler writer holds lock' >&2; exit 75; }
mkdir -p "$TOOL/generations"
TMP=$(mktemp -d "$TOOL/generations/.candidate.XXXXXXXX") || exit 74
cleanup() { rm -rf -- "$TMP"; }
trap cleanup EXIT HUP INT TERM
as --64 -o "$TMP/bridge.o" "$TOOL/ir32_machine292.S"
as --64 -o "$TMP/emitter.o" "$TOOL/ssa_machine292.S"
ld -s -pie --no-dynamic-linker --build-id=none -z noexecstack -o "$TMP/bridge" "$TMP/bridge.o"
ld -s -pie --no-dynamic-linker --build-id=none -z noexecstack -o "$TMP/emitter" "$TMP/emitter.o"
chmod 755 "$TMP/bridge" "$TMP/emitter"
# The bridge's verified IR semantics are held byte-identical to R291.
ORIG="$ROOT/tools/experimental/r291/generations/$(cat "$ROOT/tools/experimental/r291/CURRENT")/bridge"
cmp "$TMP/bridge" "$ORIG"
"$ROOT/kru" emit-ir32 "$ROOT/tests/r291/dual_compare.kru" "$TMP/dual.ir"
"$TMP/bridge" < "$TMP/dual.ir" > "$TMP/dual.kcfg"
"$TMP/emitter" < "$TMP/dual.kcfg" > "$TMP/dual.elf"
chmod 700 "$TMP/dual.elf"
# The same ELF must make both runtime choices and return a standard exit status.
set +e
printf '\003\002' | "$TMP/dual.elf" > "$TMP/true.out"
TRUE=$?
printf '\002\003' | "$TMP/dual.elf" > "$TMP/false.out"
FALSE=$?
"$TMP/dual.elf" < /dev/null > "$TMP/eof.out"
EOF_STATUS=$?
set -e
[ "$TRUE" -eq 7 ] && [ "$FALSE" -eq 10 ] && [ "$EOF_STATUS" -eq 10 ] || { echo 'R292 native ABI execution mismatch' >&2; exit 1; }
[ ! -s "$TMP/true.out" ] && [ ! -s "$TMP/false.out" ] && [ ! -s "$TMP/eof.out" ] || { echo 'R292 ABI emitted unexpected stdout' >&2; exit 1; }
# Original R291 ABI is not changed: its ELF still writes the 8-byte value.
ORIG_EMIT="$ROOT/tools/experimental/r291/generations/$(cat "$ROOT/tools/experimental/r291/CURRENT")/emitter"
"$ORIG_EMIT" < "$TMP/dual.kcfg" > "$TMP/legacy.elf"
chmod 700 "$TMP/legacy.elf"
VALUE=$(printf '\003\002' | "$TMP/legacy.elf" | od -An -tu8 | tr -d '[:space:]')
[ "$VALUE" = 7 ] || { echo 'R291 wire compatibility regression' >&2; exit 1; }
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
echo "R292 native ABI compiler tools published: $H"
