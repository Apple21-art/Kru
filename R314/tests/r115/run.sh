#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap > /dev/null
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r115.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
n=0
for input in tests/r115/fixtures/*.kru;do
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
cp "$work/return_i64.direct" "$work/sentinel"
cp "$work/sentinel" "$work/reference"
rejections=0
reject() {
 cat > "$work/bad.kru"
 if env -i PATH=/nonexistent "$PWD/kru" fast-build "$work/bad.kru" "$work/sentinel" >"$work/out" 2>"$work/err";then
  echo "R115 accepted invalid Kru code" >&2;exit 1
 fi
 test ! -s "$work/out"
 test -s "$work/err"
 cmp "$work/sentinel" "$work/reference"
 rejections=$((rejections+1))
}
# Wrong nominal type, even with identical layout.
reject <<'KRU'
struct A{x:i64} struct B{x:i64}
fn f()->A{let b:=B{x:7i64};ret b}
pub fn main()->i32{ret 0}
KRU
# Wrapper cannot silently become an integer.
reject <<'KRU'
struct A{x:i64}
fn f()->A{let a:=A{x:7i64};ret a}
pub fn main()->i32{assert_equal(f(),7i64);ret 0}
KRU
reject <<'KRU'
struct A{x:i64}
fn f()->A{let a:=A{x:7i64};ret a}
pub fn main()->i32{let i:i64:=f();ret 0}
KRU
reject <<'KRU'
struct A{x:i64}
fn f()->A{let a:=A{x:7i64};ret a}
pub fn main()->i32{let a:=f()+1i64;ret 0}
KRU
reject <<'KRU'
struct A{x:i64}
fn f()->A{let a:=A{x:7i64};ret a}
pub fn main()->i32{let n:=f().x;ret 0}
KRU
reject <<'KRU'
struct A{x:i64} struct B{x:i64}
fn f()->A{let a:=A{x:7i64};ret a}
pub fn main()->i32{let b:B:=f();ret 0}
KRU
# Main is a scalar startup ABI; return-aggregate unsupported.
reject <<'KRU'
struct A{x:i32}
pub fn main()->A{let a:=A{x:0};ret a}
KRU
# R134: two-GPR source returns are supported since R128/R129. Exercise
# the formerly negative program and observe both fields, rather than waive it.
cat > "$work/promoted-return.kru" <<'KRU'
struct A{x:i64,y:i64}
fn f()->A{let a:=A{x:1i64,y:2i64};ret a}
pub fn main()->i32{let a:=f();assert_equal(a.x,1i64);assert_equal(a.y,2i64);ret 0}
KRU
for promoted_mode in fast-build build;do
  ./kru "$promoted_mode" "$work/promoted-return.kru" "$work/promoted-return.elf"
  "$work/promoted-return.elf"
done
# A scalar function cannot return a struct local.
reject <<'KRU'
struct A{x:i32}
fn f()->i32{let a:=A{x:7};ret a}
pub fn main()->i32{ret 0}
KRU
# Wrapper-return function cannot forward a different nominal type.
reject <<'KRU'
struct A{x:i64} struct B{x:i64}
fn f()->A{let a:=A{x:7i64};ret a}
fn g()->B{ret f()}
pub fn main()->i32{ret 0}
KRU
# R116 permits exact-nominal nested wrappers; a mismatched wrapper must reject.
reject <<'KRU'
struct A{x:i64} struct B{x:i64}
fn f()->B{let b:=B{x:7i64};ret b}
fn g(a:A)->i64{ret a.x}
pub fn main()->i32{let x:=g(f());ret 0}
KRU
printf 'R115 PASS: %d positive programs x direct/linked/SSA replay, %d atomic rejection gates, native bootstrap\n' "$n" "$rejections"
