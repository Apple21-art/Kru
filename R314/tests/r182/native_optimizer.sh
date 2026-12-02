#!/bin/sh
# Native compiler optimization checks. No Python, C, LLVM, or host linker
# is used by Kru when compiling .kru files. /bin/sh acts as an external oracle.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
checks=0
run_code() {
  label=$1; want=$2
  "$ROOT/kru" wide-build "$T/$label.kru" "$T/$label.opt.elf" 2>"$T/diagnostic"
  "$ROOT/kru" build "$T/$label.kru" "$T/$label.orig.elf" 2>>"$T/diagnostic"
  set +e
  "$T/$label.opt.elf" >/dev/null 2>&1; opt=$?
  "$T/$label.orig.elf" >/dev/null 2>&1; old=$?
  set -e
  if [ "$opt" -ne "$want" ] || [ "$old" -ne "$want" ]; then
    echo "FAIL $label expected=$want opt=$opt original=$old" >&2
    cat "$T/$label.kru" >&2
    cat "$T/diagnostic" >&2
    exit 1
  fi
  checks=$((checks+1))
}
# The pass should fold an expression tree and prune unused intermediate values.
cat >"$T/constant.kru" <<'SRC'
fn main() -> i32 {
  let a := 11;
  let b := a * 2;
  let c := b + 3;
  ret c;
}
SRC
run_code constant 25
bytes=$(wc -c <"$T/constant.opt.elf")
[ "$bytes" -le 340 ] || { echo "FAIL optimizer did not remove dead expression tree ($bytes B)" >&2; exit 1; }
checks=$((checks+1))
# Constant guards and a reachable loop: only the unreachable side is pruned.
cat >"$T/guards.kru" <<'SRC'
fn main() -> i32 {
  var result := 0;
  var n := 0;
  while n < 7 {
    n += 1;
    if 0 { result += 100; } else { result += 2; }
    if 1 { result += n; } else { result += 200; }
  }
  ret result;
}
SRC
run_code guards 42
# True full-width 64-bit constants must not be truncated to immediate32.
cat >"$T/i64large.kru" <<'SRC'
fn main() -> i32 {
  let a: i64 = 2147483647;
  let b: i64 = a * a;
  if b > 2147483647 { ret 71; }
  ret 0;
}
SRC
run_code i64large 71
cat >"$T/u64large.kru" <<'SRC'
fn main() -> i32 {
  let a: u64 = 2147483647;
  let b: u64 = a * 3;
  if b > a { ret 72; }
  ret 0;
}
SRC
run_code u64large 72
cat >"$T/i32wrap.kru" <<'SRC'
fn main() -> i32 {
  let a: i32 = 2147483647;
  let b: i32 = a + 1;
  if b < 0 { ret 73; }
  ret 0;
}
SRC
run_code i32wrap 73
# These exercises make immutable/mutable updates, backedges and joins matter.
i=1
while [ "$i" -le 240 ]; do
  limit=$(( i % 16 + 3 ))
  skip=$(( i % 9 + 1 ))
  break_at=$(( i % 18 + 1 ))
  bias=$(( i % 7 ))
  {
    printf 'fn main() -> i32 {\n'
    printf '  var n := 0; var sum := 0;\n'
    printf '  let bias := %s;\n' "$bias"
    printf '  let constant := 3 * 7 + 1;\n'
    printf '  while n < %s {\n' "$limit"
    printf '    n += 1;\n'
    printf '    if n == %s { continue; }\n' "$skip"
    printf '    if n > %s { break; }\n' "$break_at"
    printf '    if 0 { sum += 100; } else { sum += constant; }\n'
    printf '    if n == n { sum += n * 2 + bias; } else { sum += 150; }\n'
    printf '    let unused := n * 7 + 9;\n'
    printf '  }\n  ret sum;\n}\n'
  } >"$T/generated.kru"
  j=0; v=0
  while [ "$j" -lt "$limit" ]; do
    j=$((j+1))
    [ "$j" -eq "$skip" ] && continue
    [ "$j" -gt "$break_at" ] && break
    v=$((v+22+j*2+bias))
  done
  expected=$((v%256))
  cp "$T/generated.kru" "$T/case.kru"
  run_code case "$expected"
  rm -f "$T/case.opt.elf" "$T/case.orig.elf"
  i=$((i+1))
done
# Checked traps remain live even when their produced value would be ignored.
# This fixture exercises actual native wide-Machine checked division.
as --64 -o "$T/trap.o" "$ROOT/tests/r179/divzero.S"
objcopy --dump-section .rodata="$T/trap.wmach" "$T/trap.o"
"$ROOT/kru" wide-build "$T/trap.wmach" "$T/trap.elf"
set +e
"$T/trap.elf" >/dev/null 2>&1; trap_status=$?
set -e
[ "$trap_status" -eq 101 ] || { echo "FAIL divide-by-zero trap: $trap_status" >&2; exit 1; }
checks=$((checks+1))
echo "PASS R182 automatic native wide optimization: $checks source/trap/size checks"
for case in pressure_dynamic trap_unused unreachable_trap; do
  as --64 -o "$T/$case.o" "$ROOT/tests/r182/$case.S"
  objcopy --dump-section .rodata="$T/$case.wmach" "$T/$case.o"
  "$ROOT/kru" wide-build "$T/$case.wmach" "$T/$case.elf"
  case "$case" in pressure_dynamic) want=0 ;; trap_unused) want=101 ;; unreachable_trap) want=42 ;; esac
  set +e
  "$T/$case.elf" >/dev/null 2>&1; got=$?
  set -e
  [ "$got" -eq "$want" ] || { echo "FAIL $case: expected $want got $got" >&2; exit 1; }
  checks=$((checks+1))
done
as --64 -o "$T/invalid.o" "$ROOT/tests/r182/unassigned_ret.S"
objcopy --dump-section .rodata="$T/invalid.wmach" "$T/invalid.o"
if "$ROOT/kru" wide-build "$T/invalid.wmach" "$T/invalid.elf" >/dev/null 2>&1; then
  echo 'FAIL unassigned ret was accepted after optimization' >&2
  exit 1
fi
[ ! -e "$T/invalid.elf" ] || { echo 'FAIL malformed program published output' >&2; exit 1; }
checks=$((checks+1))
echo "PASS R182 wide-IR CFG/pressure/trap and input-integrity gates: $checks total checks"
# Typed integer/rotation/division folding under independent exact expectations.
for spec in \
  '17 -9 2 1 252' '18 -9 2 1 255' \
  '31 -9 2 2 252' '32 -9 2 2 255' \
  '35 45 8 3 5' '36 45 8 3 5' \
  '22 1 32 1 101' '23 1 32 1 101' \
  '48 1 3 4 8' '49 8 3 4 1' \
  '50 1 64 3 1' '51 2 1 3 1' \
  '19 27 14 1 10' '20 27 14 1 21' '21 27 14 1 31'; do
  set -- $spec
  as --64 --defsym OP="$1" --defsym N0="$2" --defsym N1="$3" --defsym TAG="$4" \
    -o "$T/fold.o" "$ROOT/tests/r182/fold_arith.S"
  objcopy --dump-section .rodata="$T/fold.wmach" "$T/fold.o"
  rm -f "$T/fold.elf"
  "$ROOT/kru" wide-build "$T/fold.wmach" "$T/fold.elf"
  set +e
  "$T/fold.elf" >/dev/null 2>&1; got=$?
  set -e
  [ "$got" -eq "$5" ] || { echo "FAIL type/opcode: $spec got=$got" >&2; exit 1; }
  checks=$((checks+1))
done
as --64 -o "$T/fullword.o" "$ROOT/tests/r182/fullword_udiv.S"
objcopy --dump-section .rodata="$T/fullword.wmach" "$T/fullword.o"
"$ROOT/kru" wide-build "$T/fullword.wmach" "$T/fullword.elf"
set +e
"$T/fullword.elf" >/dev/null 2>&1; got=$?
set -e
[ "$got" -eq 2 ] || { echo "FAIL u64 full-width division: $got" >&2; exit 1; }
checks=$((checks+1))
echo "PASS R182 native full-width integer/rotation/checked-division regressions: $checks total checks"
