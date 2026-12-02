#!/bin/sh
# Requires qemu-user from the system package manager. No emulation is claimed
# unless this script runs and reports every selected model PASS.
set -eu
QEMU=${QEMU_X86_64:-qemu-x86_64}
if ! command -v "$QEMU" >/dev/null 2>&1; then
  echo 'SKIP: qemu-x86_64 not installed; no CPU model was emulated' >&2
  exit 77
fi
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
cat >"$T/portability.kru" <<'SRC'
fn main() -> i32 {
    var x := 1;
    while x < 11 { x += 1; }
    ret x;
}
SRC
# Each CPU model compiles using the emulated CPU and executes the generated ELF.
# Unsupported models are failures (rather than silently omitted).
for cpu in qemu64 Conroe Opteron_G1 Opteron_G3 Westmere EPYC; do
  rm -f "$T/$cpu.elf"
  "$QEMU" -cpu "$cpu" "$ROOT/kru-wide180" "$T/portability.kru" "$T/$cpu.elf" || {
    echo "FAIL compiler on $cpu" >&2; exit 1;
  }
  set +e
  "$QEMU" -cpu "$cpu" "$T/$cpu.elf" >/dev/null 2>&1
  actual=$?
  set -e
  [ "$actual" -eq 11 ] || { echo "FAIL generated code on $cpu: exit $actual" >&2; exit 1; }
  echo "PASS $cpu: source compilation and executable"
done
echo 'PASS: all listed QEMU CPU models'
