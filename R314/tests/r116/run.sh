#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r116.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
n=0
for input in tests/r116/fixtures/*.kru; do
  name=$(basename "$input" .kru)
  env -i PATH=/nonexistent "$PWD/kru" fast-build "$PWD/$input" "$work/$name.direct"
  "$work/$name.direct"
  env -i PATH=/nonexistent "$PWD/kru" build "$PWD/$input" "$work/$name.linked"
  "$work/$name.linked"
  ./kru typed-ssa "$input" "$work/$name.ssa"
  compiler/prebuilt/kru-ssa37.elf < "$work/$name.ssa" > "$work/$name.mir"
  compiler/prebuilt/kru-machine37.elf < "$work/$name.mir" > "$work/$name.replay"
  cmp "$work/$name.direct" "$work/$name.replay"
  chmod +x "$work/$name.replay"
  "$work/$name.replay"
  n=$((n+1))
done
cp "$work/nested_i64.direct" "$work/sentinel"
cp "$work/sentinel" "$work/reference"
neg=0
reject() {
 cat > "$work/bad.kru"
 if env -i PATH=/nonexistent "$PWD/kru" fast-build "$work/bad.kru" "$work/sentinel" > "$work/out" 2> "$work/err"; then
  echo 'R116 erroneously accepted invalid Kru source' >&2
  exit 1
 fi
 test ! -s "$work/out"
 test -s "$work/err"
 cmp "$work/sentinel" "$work/reference"
 neg=$((neg+1))
}
reject <<'KRU'
struct A {x:i64} struct B {x:i64}
fn make()->B{let b:=B{x:7i64};ret b}
fn consume(a:A)->i64{ret a.x}
pub fn main()->i32{let k:=consume(make());ret 0}
KRU
reject <<'KRU'
struct A {x:i64}
fn make()->A{let b:=A{x:7i64};ret b}
pub fn main()->i32{assert_equal(make(),7i64);ret 0}
KRU
reject <<'KRU'
struct A {x:i64}
fn make()->A{let b:=A{x:7i64};ret b}
pub fn main()->i32{assert_equal(make().y,7i64);ret 0}
KRU
reject <<'KRU'
struct A {x:i64}
fn make()->A{let b:=A{x:7i64};ret b}
pub fn main()->i32{assert_equal(make().x.x,7i64);ret 0}
KRU
reject <<'KRU'
struct A {x:i64}
fn make()->A{let b:=A{x:7i64};ret b}
fn consume(a:A)->i64{ret a.x}
pub fn main()->i32{let k:=consume(make().x);ret 0}
KRU
reject <<'KRU'
struct A {x:i64}
fn make()->A{let b:=A{x:7i64};ret b}
fn consume(n:i64)->i64{ret n}
pub fn main()->i32{let k:=consume(make());ret 0}
KRU
reject <<'KRU'
struct A {x:i64}
fn make()->A{let b:=A{x:7i64};ret b}
pub fn main()->i32{let n:i64:=make();ret 0}
KRU
reject <<'KRU'
struct A{x:i64} struct B{x:i64}
fn make()->A{let a:=A{x:7i64};ret a}
pub fn main()->i32{let b:B:=make();ret 0}
KRU
reject <<'KRU'
struct A{x:i64}
fn make()->A{let a:=A{x:7i64};ret a}
fn consume(a:A)->i64{ret a.x}
pub fn main()->i32{let r:=consume(make().x);ret 0}
KRU
reject <<'KRU'
struct A{x:i64}
fn make()->A{let a:=A{x:7i64};ret a}
fn consume(a:A)->i64{ret a.x}
pub fn main()->i32{let r:=consume(make(),make());ret 0}
KRU
printf 'R116 PASS: %s positives (direct/linked/replay), %s rejection tests with atomic output preservation\n' "$n" "$neg"
