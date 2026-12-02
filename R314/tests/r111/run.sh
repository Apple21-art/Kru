#!/usr/bin/env bash
# Native-only R111 capacity, high-index ABI, canonical-IR, and atomic-failure gate.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r111.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
for n in 32 33 47 48 63 64 65 128 255 256; do
  source="$work/f$n.kru"
  : > "$source"
  # All leaf bodies remain valid under the independent 511-record budget.
  for ((i=0;i<n-1;i++)); do
    printf 'fn f%d()->i64 {ret %di64}\n' "$i" "$i" >> "$source"
  done
  printf 'pub fn main()->i32 {assert_equal(f%d(),%di64);ret 0}\n' "$((n-2))" "$((n-2))" >> "$source"
  env -i PATH=/nonexistent "$PWD/kru" fast-build "$source" "$work/f$n.direct.elf"
  "$work/f$n.direct.elf"
  env -i PATH=/nonexistent "$PWD/kru" build "$source" "$work/f$n.linked.elf"
  "$work/f$n.linked.elf"
  # Direct and linked profiles have different ELF layouts by design.
  ./kru typed-hir "$source" "$work/f$n.hir"
  ./kru typed-ssa "$source" "$work/f$n.ssa"
  compiler/prebuilt/kru-ssa37.elf < "$work/f$n.ssa" > "$work/f$n.mach"
  ./kru machine-build "$work/f$n.mach" "$work/f$n.replay.elf"
  "$work/f$n.replay.elf"
  cmp "$work/f$n.direct.elf" "$work/f$n.replay.elf"
done
# Reject the 257th source function and preserve an existing output.
cp "$work/f256.direct.elf" "$work/sentinel.elf"
cp "$work/f256.kru" "$work/overflow.kru"
printf 'fn excess()->i32{ret 0}\n' >> "$work/overflow.kru"
if env -i PATH=/nonexistent "$PWD/kru" fast-build "$work/overflow.kru" "$work/sentinel.elf" > "$work/overflow.out" 2> "$work/overflow.err"; then
  echo 'R111 FAILURE: accepted function 257' >&2;exit 1
fi
grep -q 'maximum 256 functions' "$work/overflow.err"
cmp "$work/sentinel.elf" "$work/f256.direct.elf"
# Nontrivial 64th call with a value that cannot be checked via 8-bit exit.
source="$work/high-index.kru"
printf 'pub fn main()->i32 {assert_equal(f63(),4294967297i64);ret 0}\n' > "$source"
for ((i=1;i<63;i++)); do printf 'fn f%d()->i64{ret %di64}\n' "$i" "$i" >> "$source";done
printf 'fn f63()->i64{ret 4294967297i64}\n' >> "$source"
./kru fast-build "$source" "$work/high-index.elf"
"$work/high-index.elf"
# 64-function, high-index 12-argument SysV ABI + conditional PHI witness.
abi="$work/abi64.kru"
cat > "$abi" <<'KRU'
pub fn main()->i32 {assert_equal(f63(1i64,2i64,3i64,4i64,5i64,6i64,7i64,8i64,9i64,10i64,11i64,12i64),13i64);ret 0}
KRU
for ((i=1;i<63;i++)); do printf 'fn f%d()->i64 {ret %di64}\n' "$i" "$i" >> "$abi";done
cat >> "$abi" <<'KRU'
fn f63(a0:i64,a1:i64,a2:i64,a3:i64,a4:i64,a5:i64,a6:i64,a7:i64,a8:i64,a9:i64,a10:i64,a11:i64)->i64{
 var x:=a11
 if a0<a1 {x=x+1} else {x=x+2}
 ret x
}
KRU
./kru fast-build "$abi" "$work/abi64.elf"
"$work/abi64.elf"
# An erroneous high half MUST fail even though the low 8-bit exit is identical.
sed 's/4294967297i64);ret 0/1i64);ret 0/' "$source" > "$work/high-index-bad.kru"
./kru fast-build "$work/high-index-bad.kru" "$work/high-index-bad.elf"
set +e
"$work/high-index-bad.elf" > "$work/trap.out" 2> "$work/trap.err"
result=$?
set -e
[[ "$result" == 101 ]] && grep -q '^kru:' "$work/trap.err"
printf 'R111 PASS: 32 through 256 functions, direct + linked + SSA replay; high-index 12-argument ABI + full-width oracle; 257th rejected atomically\n'
