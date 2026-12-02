#!/usr/bin/env bash
# R58.9: type-aware machine operand/result and signedness verification.
set -euo pipefail
cd "$(dirname "$0")/../.."
w=$(mktemp -d "${TMPDIR:-/tmp}/kru-r589.XXXXXXXX")
trap 'rm -rf -- "$w"' EXIT
mkdir "$w/blocked"
for t in cc gcc clang as ld nasm make python python3; do
  printf '#!/bin/sh\nexit 97\n' > "$w/blocked/$t"
  chmod +x "$w/blocked/$t"
done
export PATH="$w/blocked:$PATH"
byte() { od -An -tu1 -j "$2" -N1 "$1" | tr -d '[:space:]'; }
u16() { od -An -tu2 -j "$2" -N2 "$1" | tr -d '[:space:]'; }
u32() { od -An -tu4 -j "$2" -N4 "$1" | tr -d '[:space:]'; }
run_status() { local rc; set +e; "$@" >/dev/null 2>&1;rc=$?;set -e;printf '%s' "$rc"; }
reject_atomic() {
  local f=$1
  printf 'DO-NOT-REPLACE' > "$w/protected.elf"
  [[ $(run_status ./kru machine-build "$f" "$w/protected.elf") != 0 ]] || {
    echo "R58.9 accepted malformed typed Machine IR $f" >&2; exit 1;
  }
  [[ $(cat "$w/protected.elf") == DO-NOT-REPLACE ]] || {
    echo 'R58.9 failed to preserve output on rejected Machine IR' >&2;exit 1;
  }
  rejected=$((rejected+1))
}
# Two standalone arithmetic functions give us native i64 ADD and u64 UDIV.
cat > "$w/arith.kru" <<'KRU'
fn arith() -> i64 {
    let a := 40i64
    let b := 2i64
    ret a + b
}
fn unsigned_div() -> u64 {
    let a := 84u64
    let b := 2u64
    ret a / b
}
pub fn main() -> i32 {
    let a := arith()
    let b := unsigned_div()
    if a == 42i64 && b == 42u64 { ret 42 }
    ret 0
}
KRU
./kru typed-machine "$w/arith.kru" "$w/arith.kmach"
./kru build "$w/arith.kru" "$w/a.elf"
./kru build "$w/arith.kru" "$w/b.elf"
cmp "$w/a.elf" "$w/b.elf"
[[ $(run_status "$w/a.elf") == 42 ]]
./kru machine-build "$w/arith.kmach" "$w/machine.elf"
[[ $(run_status "$w/machine.elf") == 42 ]]
F=$(u32 "$w/arith.kmach" 8); N=$(u32 "$w/arith.kmach" 12)
[[ $F == 3 && $N -gt 0 ]]
core=$((16 + F*8)); witness=$((core + N*8 + 16))
# Function zero is main, function one is u64 division, function two i64 add.
f1=$(u16 "$w/arith.kmach" 24)
f1count=$(u16 "$w/arith.kmach" 26)
f2=$(u16 "$w/arith.kmach" 32)
f2count=$(u16 "$w/arith.kmach" 34)
addidx=-1
for ((i=f2;i<f2+f2count;i++)); do
  [[ $(byte "$w/arith.kmach" "$((core + i*8))") != 2 ]] || { addidx=$i;break; }
done
[[ $addidx -ge 0 ]]
dividx=-1
for ((i=f1;i<f1+f1count;i++)); do
  [[ $(byte "$w/arith.kmach" "$((core + i*8))") != 35 ]] || { dividx=$i;break; }
done
[[ $dividx -ge 0 ]]
rejected=0
# Both operand tags agree with each other but NOT with the i64 ADD result.
# R58.8 allowed this forgery; R58.9 rejects it.
cp "$w/arith.kmach" "$w/bad-result.kmach"
a=$(byte "$w/arith.kmach" "$((core + addidx*8 + 2))")
b=$(byte "$w/arith.kmach" "$((core + addidx*8 + 3))")
for reg in "$a" "$b"; do
  printf '\003' | dd of="$w/bad-result.kmach" bs=1 seek="$((witness + 2*273 + 17 + reg))" conv=notrunc status=none
done
reject_atomic "$w/bad-result.kmach"
# Forged u64 signed division with internally consistent source/result tags:
# the same bits now mean a different operation for high-bit-set values.
cp "$w/arith.kmach" "$w/bad-div.kmach"
printf '\037' | dd of="$w/bad-div.kmach" bs=1 seek="$((core + dividx*8))" conv=notrunc status=none
reject_atomic "$w/bad-div.kmach"
# Likewise a signed i64 SAR cannot be changed to logical unsigned SHR.
cat > "$w/shift.kru" <<'KRU'
fn shift(a:i64,b:i64)->i64 { ret a >> b }
pub fn main()->i32 { ret cast<i32>(shift(-8i64,1i64)+46i64) }
KRU
./kru typed-machine "$w/shift.kru" "$w/shift.kmach"
./kru build "$w/shift.kru" "$w/shift.elf"
[[ $(run_status "$w/shift.elf") == 42 ]]
F=$(u32 "$w/shift.kmach" 8);N=$(u32 "$w/shift.kmach" 12);core=$((16 + F*8))
sidx=-1
for ((i=0;i<N;i++));do
  [[ $(byte "$w/shift.kmach" "$((core+i*8))") != 30 ]] || { sidx=$i;break; }
done
[[ $sidx -ge 0 ]]
cp "$w/shift.kmach" "$w/bad-shift.kmach"
printf '\042' | dd of="$w/bad-shift.kmach" bs=1 seek="$((core+sidx*8))" conv=notrunc status=none
reject_atomic "$w/bad-shift.kmach"
# An unsigned u64 comparison must never be reinterpreted as signed LT.
cat > "$w/compare.kru" <<'KRU'
fn compare(a:u64,b:u64)->u64 { if a < b { ret 42u64 } ret 1u64 }
pub fn main()->i32 { ret cast<i32>(compare(1u64,2u64)) }
KRU
./kru typed-machine "$w/compare.kru" "$w/compare.kmach"
./kru build "$w/compare.kru" "$w/compare.elf"
[[ $(run_status "$w/compare.elf") == 42 ]]
F=$(u32 "$w/compare.kmach" 8);N=$(u32 "$w/compare.kmach" 12);core=$((16 + F*8))
cidx=-1
for ((i=0;i<N;i++));do
  [[ $(byte "$w/compare.kmach" "$((core+i*8))") != 33 ]] || { cidx=$i;break; }
done
[[ $cidx -ge 0 ]]
cp "$w/compare.kmach" "$w/bad-compare.kmach"
printf '\030' | dd of="$w/bad-compare.kmach" bs=1 seek="$((core+cidx*8))" conv=notrunc status=none
reject_atomic "$w/bad-compare.kmach"
# Valid checked narrowing retains its observable panic on an unused result.
cat > "$w/trap.kru" <<'KRU'
pub fn main() -> i32 {
    let n := 4_294_967_295u32
    ret cast<i32>(n)
}
KRU
./kru build "$w/trap.kru" "$w/trap.elf"
[[ $(run_status "$w/trap.elf") == 101 ]]
# Legacy KRMACH31 is still supported and codegens the same instructions.
./kru source-machine "$w/arith.kru" "$w/legacy.kmach"
./kru machine-build "$w/legacy.kmach" "$w/legacy.elf"
cmp "$w/legacy.elf" "$w/machine.elf"
echo "R58.9 PASS: 4 demonstrated malformed-type rejections, 2 native 42 returns, checked cast trap 101, deterministic ELF, fail-atomic outputs and legacy compatibility; host tools blocked"
