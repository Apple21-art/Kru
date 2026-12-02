#!/bin/sh
# Optional, real execution gate (not a static ISA scan). Returns SKIP=77.
set -eu
QEMU=${QEMU_X86_64:-qemu-x86_64}
if ! command -v "$QEMU" >/dev/null 2>&1; then
  echo 'SKIP: qemu-x86_64 unavailable; R188 CPU-model compatibility not certified' >&2
  exit 77
fi
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
cat > "$T/cpu.kru" <<'KRU'
fn foo(a:i8,b:i8)->i8 {ret a+b;}
fn bar(a:u16,b:u16)->u16 {ret a+b;}
fn main()->i32 {
 let a:i8=127; let b:i8=1;
 let c:u16=65535; let d:u16=1;
 if foo(a,b)==-128 && bar(c,d)==0 {ret 37;}
 ret 0;
}
KRU
cat > "$T/echo.kru" <<'KRU'
fn main()->i32 {var c:=getc(); while c>=0 {putc(c); c=getc();} ret 0;}
KRU
printf 'x\000\377Kru!\n' > "$T/input"
for cpu in qemu64 Conroe Opteron_G1 Westmere EPYC; do
  "$QEMU" -cpu "$cpu" "$ROOT/kru-wide180" "$T/cpu.kru" "$T/$cpu.elf"
  set +e
  "$QEMU" -cpu "$cpu" "$T/$cpu.elf" >/dev/null
  status=$?
  set -e
  [ "$status" -eq 37 ] || { echo "FAIL $cpu narrow result: $status" >&2; exit 1; }
  "$QEMU" -cpu "$cpu" "$ROOT/kru-wide180" "$T/echo.kru" "$T/$cpu.echo"
  "$QEMU" -cpu "$cpu" "$T/$cpu.echo" < "$T/input" > "$T/$cpu.output"
  cmp "$T/input" "$T/$cpu.output"
  echo "PASS $cpu: compile, narrow arithmetic and binary stdin I/O"
done
