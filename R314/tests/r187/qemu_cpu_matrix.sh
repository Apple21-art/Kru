#!/bin/sh
# Opt-in cross-generation emulator matrix. The script reports SKIP (77)
# when QEMU is absent, never a false PASS. Every CPU model is mandatory.
set -eu
QEMU=${QEMU_X86_64:-qemu-x86_64}
if ! command -v "$QEMU" >/dev/null 2>&1; then
  echo 'SKIP: qemu-x86_64 unavailable; no R187 CPU-model coverage established' >&2
  exit 77
fi
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
cat > "$T/portable.kru" <<'KRU'
fn factorial(n:i32)->i32 {
  if n<=1 {ret 1;}
  ret n*factorial(n-1);
}
fn main()->i32 {
 puts("x86-64 baseline\n");
 let v:u32=4294967295;
 if v/31 == 138547332 && factorial(5)==120 {ret 9;}
 ret 0;
}
KRU
for cpu in qemu64 Conroe Opteron_G1 Westmere EPYC; do
  "$QEMU" -cpu "$cpu" "$ROOT/kru-wide180" "$T/portable.kru" "$T/$cpu.elf" || { echo "FAIL compile $cpu" >&2; exit 1; }
  set +e
  "$QEMU" -cpu "$cpu" "$T/$cpu.elf" > "$T/$cpu.out"
  status=$?
  set -e
  [ "$status" -eq 9 ] || { echo "FAIL native return $cpu: $status" >&2; exit 1; }
  printf 'x86-64 baseline\n' > "$T/want"
  cmp "$T/want" "$T/$cpu.out"
  echo "PASS $cpu: native source compilation and output"
done
