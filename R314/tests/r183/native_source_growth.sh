#!/bin/sh
# R183 assembly-native wide source/compiler regressions.
# No Python/C/LLVM in native compilation or this test harness.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
CHECKS=0
wide=${WIDE:-$ROOT/kru}
wide_compile() {
  if [ "$wide" = "$ROOT/kru" ]; then
    "$wide" wide-build "$1" "$2"
  else
    "$wide" "$1" "$2"
  fi
}
expect_exit() {
  label=$1
  want=$2
  wide_compile "$T/$label.kru" "$T/$label.elf"
  set +e
  "$T/$label.elf" >/dev/null 2>&1
  got=$?
  set -e
  if [ "$got" -ne "$want" ]; then
    echo "FAIL $label: native wide got=$got expected=$want" >&2
    exit 1
  fi
  CHECKS=$((CHECKS+1))
}
compare_full() {
  label=$1
  "$ROOT/kru" build "$T/$label.kru" "$T/$label.narrow.elf"
  set +e
  "$T/$label.narrow.elf" >/dev/null 2>&1
  got=$?
  set -e
  wide_status=$2
  if [ "$got" -ne "$wide_status" ]; then
    echo "FAIL narrow-vs-wide $label: narrow=$got wide=$wide_status" >&2
    exit 1
  fi
  CHECKS=$((CHECKS+1))
}
cat > "$T/alias.kru" <<'KRU'
fn main()->i32 { let first := 17; var second := first; second += 29; ret first; }
KRU
expect_exit alias 17
compare_full alias 17
cat > "$T/shadow.kru" <<'KRU'
fn main()->i32 {
 let x := 3; var total := x;
 if 1 { let x := 5; total += x; }
 ret total + x;
}
KRU
expect_exit shadow 11
compare_full shadow 11
cat > "$T/for.kru" <<'KRU'
fn main()->i32 {
 var sum := 0;
 var upper := 10;
 for i in 1..upper {
   upper = 2;
   if i == 5 { continue; }
   if i == 8 { break; }
   sum += i;
 }
 ret sum;
}
KRU
expect_exit for 23
compare_full for 23
cat > "$T/nested.kru" <<'KRU'
fn main()->i32 {
 var sum := 0;
 for i in 0..4 {
   for j in 0..7 {
     if j == 3 { continue; }
     if j == 6 { break; }
     sum += i + j;
   }
 }
 ret sum;
}
KRU
expect_exit nested 78
compare_full nested 78
cat > "$T/negative.kru" <<'KRU'
fn main()->i32 { var s := 0; for i in -3..3 { s += i; } ret s; }
KRU
expect_exit negative 253
compare_full negative 253
cat > "$T/shadow_loop.kru" <<'KRU'
fn main()->i32 {
 let i := 100; var s := 0;
 for i in 0..3 { s += i; }
 ret s + i;
}
KRU
expect_exit shadow_loop 103
compare_full shadow_loop 103
cat > "$T/empty.kru" <<'KRU'
fn main()->i32 { var s := 9; for i in 10..2 { s += i; } ret s; }
KRU
expect_exit empty 9
compare_full empty 9
cat > "$T/bitops.kru" <<'KRU'
fn main()->i32 {
 let a := 20 / 3;
 let b := 20 % 3;
 let c := ((a & 7) ^ 1) | 8;
 let d := (c << 1) >> 2;
 ret a + b + d;
}
KRU
expect_exit bitops 15
compare_full bitops 15
cat > "$T/negative_div.kru" <<'KRU'
fn main()->i32 { let a := -17; let b := a / 5; let c := a % 5; ret b + c + 10; }
KRU
expect_exit negative_div 5
compare_full negative_div 5
cat > "$T/u64loop.kru" <<'KRU'
fn main()->i32 {
 let start: u64 = 4; let end: u64 = 11;
 var sum: u64 = 0;
 for i in start..end { sum += i; }
 if sum > 40 { ret 1; }
 ret 0;
}
KRU
expect_exit u64loop 1
# The complete compiler may use different integer source typing; compare
# only if the existing narrow frontend accepts this form.
cat > "$T/comment.kru" <<'KRU'
/* nested /* inner */ end */
fn main() -> i32 {
 let value := 9; /* more /* comments */ here */
 ret value;
}
KRU
expect_exit comment 9
{ printf '\357\273\277'; cat "$T/comment.kru"; } > "$T/bom.kru"
expect_exit bom 9
cat > "$T/shifttrap.kru" <<'KRU'
fn main()->i32 { let n := 32; let x := 1 << n; ret 0; }
KRU
expect_exit shifttrap 101
cat > "$T/divtrap.kru" <<'KRU'
fn main()->i32 { let x := 10; var y := 0; let z := x / y; ret 7; }
KRU
expect_exit divtrap 101
cat > "$T/badfor.kru" <<'KRU'
fn main()->i32 { for i in 0..3 { i = 2; } ret 0; }
KRU
if wide_compile "$T/badfor.kru" "$T/badfor.elf" >"$T/error" 2>&1; then
  echo 'FAIL immutable for variable accepted' >&2; exit 1
fi
[ ! -e "$T/badfor.elf" ] || { echo 'FAIL invalid for published output' >&2; exit 1; }
CHECKS=$((CHECKS+1))
cat > "$T/unclosed.kru" <<'KRU'
fn main()->i32 { /* never closed
KRU
if wide_compile "$T/unclosed.kru" "$T/unclosed.elf" >"$T/error" 2>&1; then
  echo 'FAIL unterminated block comment accepted' >&2; exit 1
fi
[ ! -e "$T/unclosed.elf" ] || { echo 'FAIL malformed source published output' >&2; exit 1; }
CHECKS=$((CHECKS+1))
# Hundreds/thousands of *dynamic*, non-foldable, repeated operations inside
# a loop. This exercises the full record verifier and emitter, not a constant.
for n in 800 2000 4000; do
  file="$T/long$n.kru"
  {
    echo 'fn main()->i32 { var s := 0; var i := 0; while i < 2 { i += 1;'
    j=0
    while [ "$j" -lt "$n" ]; do echo ' s += i;'; j=$((j+1)); done
    echo '} ret s; }'
  } > "$file"
  want=$((n*3%256))
  expect_exit "long$n" "$want"
done
# The verifier must handle thousands of distinct, typed identities, not
# just repeated writes to one register. This also tests source local tables.
{
  echo 'fn main()->i32 {'
  j=0
  while [ "$j" -lt 2000 ]; do echo "let x$j := $j;"; j=$((j+1)); done
  echo 'ret x1999;'
  echo '}'
} > "$T/locals2000.kru"
expect_exit locals2000 207
# Failing capacity must not leave a runnable output behind.
{
  echo 'fn main()->i32 { var s := 0; var i := 0; while i < 2 { i += 1;'
  j=0; while [ "$j" -lt 4100 ]; do echo 's += i;'; j=$((j+1)); done
  echo '} ret s; }'
} > "$T/toolong.kru"
if wide_compile "$T/toolong.kru" "$T/toolong.elf" >"$T/error" 2>&1; then
  echo 'FAIL large function overflow accepted' >&2; exit 1
fi
[ ! -e "$T/toolong.elf" ] || { echo 'FAIL capacity rejection published output' >&2; exit 1; }
CHECKS=$((CHECKS+1))
# Deterministic differential loop suite, bounded to avoid signed overflow.
n=1
while [ "$n" -le 60 ]; do
  max=$((n % 17 + 1))
  skip=$((n % 11))
  bias=$((n % 13))
  {
    echo 'fn main()->i32 { var sum := 0;'
    echo "for i in 0..$max {"
    echo "  if i == $skip { continue; }"
    echo "  sum += (i ^ $bias) & 31;"
    echo '}'
    echo 'ret sum; }'
  } > "$T/gen.kru"
  rm -f "$T/gen.elf" "$T/gen.narrow.elf"
  wide_compile "$T/gen.kru" "$T/gen.elf"
  "$ROOT/kru" build "$T/gen.kru" "$T/gen.narrow.elf"
  set +e
  "$T/gen.elf" >/dev/null 2>&1; a=$?
  "$T/gen.narrow.elf" >/dev/null 2>&1; b=$?
  set -e
  if [ "$a" -ne "$b" ]; then echo "FAIL differential $n: wide=$a narrow=$b" >&2; exit 1; fi
  CHECKS=$((CHECKS+1))
  n=$((n+1))
done
echo "PASS R183 native wide-source capacity, operations, aliasing, loops, traps: $CHECKS checks"
# Sparse predecessor lists handle more than the historical 512 incoming edges.
# Keep conditions dynamic so the verifier must visit every original edge.
{
  echo 'fn main()->i32 {var i:=0; while i < 1 {i += 1;'
  j=0
  while [ "$j" -lt 700 ]; do
    echo "if i == $((j+100)) { break; }"
    j=$((j+1))
  done
  echo '} ret i; }'
} > "$T/fanin700.kru"
expect_exit fanin700 1
echo 'PASS R183 native sparse CFG verifier: 700 potential break edges'
