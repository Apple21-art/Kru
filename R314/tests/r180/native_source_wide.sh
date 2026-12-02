#!/bin/sh
# R180 deterministic assembly-only source compiler regression; no Python needed.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
pass=0
check() {
  name=$1; expected=$2
  "$ROOT/kru" wide-build "$T/$name.kru" "$T/$name.elf" >"$T/$name.stdout" 2>"$T/$name.stderr" || {
    cat "$T/$name.stderr" >&2; echo "FAIL compilation: $name" >&2; exit 1;
  }
  set +e
  "$T/$name.elf" >/dev/null 2>&1
  actual=$?
  set -e
  [ "$actual" -eq "$expected" ] || { echo "FAIL $name: expected $expected, got $actual" >&2; exit 1; }
  pass=$((pass+1))
  echo "PASS $name => $actual"
}
cat >"$T/simple.kru" <<'SRC'
fn main() -> i32 { let x := 7; let y := x + 5; ret y; }
SRC
check simple 12
cat >"$T/control.kru" <<'SRC'
fn main() -> i32 {
  var i := 0; var sum := 0;
  while i < 10 {
    i += 1;
    if i == 5 { continue; }
    if i == 9 { break; }
    sum += i;
  }
  ret sum;
}
SRC
check control 31
cat >"$T/typed.kru" <<'SRC'
fn main() -> i64 {
  let a: i64 = 80;
  let b: i64 = 4;
  var c: i64 = a * b;
  c -= 26;
  ret c;
}
SRC
check typed 38
cat >"$T/nested.kru" <<'SRC'
fn main() -> i32 {
  var i := 0; var sum := 0;
  while i < 4 {
    var j := 0;
    while j < 5 {
      j += 1;
      if j == 2 { continue; }
      if j == 4 { break; }
      sum += i;
    }
    i += 1;
  }
  ret sum;
}
SRC
check nested 12
cat >"$T/negative.kru" <<'SRC'
fn main() -> i32 { let a := -7; let b := 10; ret a + b; }
SRC
check negative 3
# 301 distinct virtual identities from regular source (old narrow frontend fails).
{
  echo 'fn main() -> i32 {'
  echo '  let x0 := 1;'
  i=1
  while [ "$i" -le 300 ]; do
    prev=$((i-1))
    echo "  let x$i := x$prev + x0;"
    i=$((i+1))
  done
  echo '  ret x300;'
  echo '}'
} >"$T/wide301.kru"
check wide301 45
# 255 simultaneously live locals, 509 virtual IDs and 510 machine records.
{
  echo 'fn main() -> i32 {'
  i=0
  while [ "$i" -lt 255 ]; do
    echo "  let v$i := 1;"
    i=$((i+1))
  done
  printf '  ret '
  i=0
  while [ "$i" -lt 255 ]; do
    [ "$i" -eq 0 ] || printf ' + '
    printf 'v%s' "$i"
    i=$((i+1))
  done
  printf ';\n}\n'
} >"$T/pressure255.kru"
check pressure255 255
cat >"$T/immutable.kru" <<'SRC'
fn main() -> i32 { let a := 2; a = 3; ret a; }
SRC
if "$ROOT/kru" wide-build "$T/immutable.kru" "$T/immutable.elf" >/dev/null 2>&1; then
  echo 'FAIL immutable assignment accepted' >&2; exit 1
fi
[ ! -e "$T/immutable.elf" ] || { echo 'FAIL partial output published' >&2; exit 1; }
pass=$((pass+1)); echo 'PASS immutable assignment rejection'
# The original KRMAC178 backend input remains supported.
for x in pressure255 call16 loop diamond large_id f64 divoverflow udiv_full divzero; do
  as --64 -o "$T/$x.o" "$ROOT/tests/r179/$x.S"
  objcopy --dump-section .rodata="$T/$x.wmach" "$T/$x.o"
  "$ROOT/kru" wide-build "$T/$x.wmach" "$T/fixture_$x.elf" >/dev/null
  case "$x" in pressure255) expect=128;; call16) expect=136;; loop) expect=190;; diamond) expect=9;; large_id) expect=123;; f64) expect=2;; divoverflow|divzero) expect=101;; udiv_full) expect=255;; esac
  set +e
  "$T/fixture_$x.elf" >/dev/null 2>&1
  actual=$?
  set -e
  [ "$actual" -eq "$expect" ] || { echo "FAIL R179 $x: $actual" >&2; exit 1; }
  pass=$((pass+1))
done
echo "PASS 9 inherited wide-Machine fixtures"
echo "SUCCESS $pass native source/wide regression checks"
