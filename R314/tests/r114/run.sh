#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
w=$(mktemp -d "${TMPDIR:-/tmp}/kru-r114.XXXXXXXX")
trap 'rm -rf -- "$w"' EXIT
n=0
for f in tests/r114/fixtures/*.kru;do
 name=${f##*/}; name=${name%.kru}
 env -i PATH=/nonexistent "$PWD/kru" fast-build "$PWD/$f" "$w/$name.direct"
 "$w/$name.direct"
 env -i PATH=/nonexistent "$PWD/kru" build "$PWD/$f" "$w/$name.linked"
 "$w/$name.linked"
 ./kru typed-ssa "$f" "$w/$name.ssa"
 compiler/prebuilt/kru-ssa37.elf < "$w/$name.ssa" > "$w/$name.mir"
 compiler/prebuilt/kru-machine37.elf < "$w/$name.mir" > "$w/$name.replay"
 cmp "$w/$name.direct" "$w/$name.replay"
 chmod +x "$w/$name.replay"
 "$w/$name.replay"
 n=$((n+1))
done
cp "$w/value_copy.direct" "$w/sentinel"
cp "$w/sentinel" "$w/reference"
neg=0
reject() {
 cat > "$w/rejected.kru"
 if env -i PATH=/nonexistent "$PWD/kru" fast-build "$w/rejected.kru" "$w/sentinel" >"$w/out" 2>"$w/err";then
  echo 'R114 accepted invalid source' >&2;exit 1
 fi
 test ! -s "$w/out"
 test -s "$w/err"
 cmp "$w/sentinel" "$w/reference"
 neg=$((neg+1))
}
reject <<'KRU'
struct A{x:i32} struct B{x:i32}
pub fn main()->i32{let a:=A{x:1};let b:B:=a;ret 0}
KRU
reject <<'KRU'
struct A{x:i32} struct B{x:i32}
pub fn main()->i32{var a:=A{x:1};let b:=B{x:7};a=b;ret 0}
KRU
reject <<'KRU'
struct A{x:i32}
pub fn main()->i32{let a:=A{x:1};let b:=a;a=b;ret 0}
KRU
reject <<'KRU'
struct A{x:i32}
pub fn main()->i32{var a:=A{x:1};let b:=a;a+=b;ret 0}
KRU
reject <<'KRU'
struct A{x:i32}
pub fn main()->i32{let a:A:=42;ret 0}
KRU
reject <<'KRU'
struct A{x:i32}
pub fn main()->i32{let a:i32:=A{x:7};ret 0}
KRU
reject <<'KRU'
struct A{x:i32}
pub fn main()->i32{let a:A:=A{x:7};let b:=a.x;let c:A:=b;ret 0}
KRU
reject <<'KRU'
struct A{x:i32}
pub fn main()->i32{var a:=A{x:7};let b:=A{x:8};let r:=ref a.x;a=b;ret 0}
KRU
reject <<'KRU'
struct A{x:i32}
pub fn main()->i32{var a:=A{x:7};let b:=A{x:8};let r:=ref a.x;a=a;ret 0}
KRU
reject <<'KRU'
struct A{x:i32}
pub fn main()->i32{var a:=A{x:7};let b:=a;ret b}
KRU
reject <<'KRU'
struct A{x:i32}
pub fn main()->i32{var a:=A{x:7};let r:=ref a.x;ret r}
KRU
# R125 now supports mixed-width two-register INTEGER arguments.
reject <<'KRU'
struct P{x:i32}
struct Q{x:i32}
fn f(p:P)->i32{ret p.x}
pub fn main()->i32{let q:=Q{x:2};ret f(q)}
KRU
reject <<'KRU'
struct P{x:i32}
fn f(p:P)->i32{ret p.x}
pub fn main()->i32{ret f(4)}
KRU
reject <<'KRU'
struct P{x:i64}
pub fn main(p:P)->i32{ret 0}
KRU
# R134: two-GPR source returns are supported since R128/R129. Exercise
# the formerly negative program and observe both fields, rather than waive it.
cat > "$w/promoted-return.kru" <<'KRU'
struct P{x:i64,y:i64}
fn f(p:P)->P{ret p}
pub fn main()->i32{let p:=P{x:7i64,y:9i64};let q:=f(p);assert_equal(q.x,7i64);assert_equal(q.y,9i64);ret 0}
KRU
for promoted_mode in fast-build build;do
  ./kru "$promoted_mode" "$w/promoted-return.kru" "$w/promoted-return.elf"
  "$w/promoted-return.elf"
done
printf 'R114 PASS: %d positive fixtures, %d atomic rejection tests (direct/linked/replay), native bootstrap\n' "$n" "$neg"
