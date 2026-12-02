#!/bin/sh
# OPTIONAL actual emulation gate: requires user-provided qemu-x86_64.
# No pass is reported if QEMU or a requested CPU model is unavailable.
set -eu
QEMU=${QEMU_X86_64:-qemu-x86_64}
command -v "$QEMU" >/dev/null 2>&1 || { echo 'SKIP QEMU not installed: no emulated CPU verified' >&2; exit 77; }
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
cat > "$T/multi.kru" <<'KRU'
fn main()->i32 { ret fib(10)+sum(4,7); }
fn sum(x:i32,y:i32)->i32 { ret x+y; }
fn fib(x:i32)->i32 { if x < 2 {ret x;} ret fib(x-1)+fib(x-2); }
KRU
for cpu in qemu64 Conroe Opteron_G1 Opteron_G3 Westmere EPYC; do
    rm -f "$T/$cpu.elf"
    "$QEMU" -cpu "$cpu" "$ROOT/kru" wide-build "$T/multi.kru" "$T/$cpu.elf" || {
       echo "FAIL compilation under $cpu" >&2; exit 1;
    }
    set +e
    "$QEMU" -cpu "$cpu" "$T/$cpu.elf" >/dev/null 2>&1
    got=$?
    set -e
    [ "$got" -eq 66 ] || { echo "FAIL $cpu exited $got, expected 66" >&2; exit 1; }
    echo "PASS $cpu compiler and executable"
done
