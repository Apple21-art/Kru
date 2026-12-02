#!/usr/bin/env bash
# R113: native mixed-width local aggregate value and local field borrowing gates.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
w=$(mktemp -d "${TMPDIR:-/tmp}/kru-r113.XXXXXXXX")
trap 'rm -rf -- "$w"' EXIT
for f in tests/r113/fixtures/*.kru; do
  name=${f##*/}; name=${name%.kru}
  env -i PATH=/nonexistent "$PWD/kru" fast-build "$PWD/$f" "$w/$name.direct"
  "$w/$name.direct"
  env -i PATH=/nonexistent "$PWD/kru" build "$PWD/$f" "$w/$name.linked"
  "$w/$name.linked"
  ./kru typed-ssa "$f" "$w/$name.ssa"
  compiler/prebuilt/kru-ssa37.elf < "$w/$name.ssa" > "$w/$name.mach"
  ./kru machine-build "$w/$name.mach" "$w/$name.replay"
  cmp "$w/$name.direct" "$w/$name.replay"
  "$w/$name.replay"
done
cp "$w/mixed_widths.direct" "$w/sentinel"
cp "$w/sentinel" "$w/reference"
reject() {
  cat > "$w/rejected.kru"
  if env -i PATH=/nonexistent "$PWD/kru" fast-build "$w/rejected.kru" "$w/sentinel" >"$w/rejected.out" 2>"$w/rejected.err"; then
    echo 'R113 unexpectedly accepted a rejected source' >&2;exit 1
  fi
  test ! -s "$w/rejected.out"
  cmp "$w/sentinel" "$w/reference"
}
reject <<'KRU'
struct P{x:i64} pub fn main()->i32{let p:=P{x:42u32};ret 0}
KRU
reject <<'KRU'
struct P{x:u64} pub fn main()->i32{let p:=P{x:-1i64};ret 0}
KRU
reject <<'KRU'
struct P{x:u32} pub fn main()->i32{let p:=P{x:4294967296u64};ret 0}
KRU
reject <<'KRU'
struct P{x:i64} pub fn main()->i32{let p:=P{x:42i64};let r:=ref p;ret 0}
KRU
reject <<'KRU'
struct P{x:i64} pub fn main()->i32{let p:=P{x:42i64};let r:=ref p.z;ret r@}
KRU
reject <<'KRU'
struct P{x:i64} pub fn main()->i32{let p:=P{x:42i64};let r:=ref p.x;ret r}
KRU
reject <<'KRU'
struct P{x:i64} pub fn main()->i32{let p:=P{x:42i64};let r:=ref p.x;let s:=ref r;ret s@}
KRU
reject <<'KRU'
struct P{x:f64} pub fn main()->i32{let p:=P{x:42};ret 0}
KRU
reject <<'KRU'
struct P{x:i64,y:i64} pub fn main()->i32{let p:=P{x:42i64};ret 0}
KRU
reject <<'KRU'
struct P{x:i64} pub fn main()->i32{var p:=P{x:42i64};let r:=ref p.x;p.x=43i64;ret 0}
KRU
reject <<'KRU'
struct P{x:i64} pub fn main()->i32{let p:=P{x:42i64};p.x=43i64;ret 0}
KRU
reject <<'KRU'
struct P{x:i64} pub fn main()->i32{var p:=P{x:42i64};let r:=ref p.x;p.x+=1i64;ret 0}
KRU
printf 'R113 PASS: five positive fixtures direct/linked/SSA replay, 12 negative atomic gates, native bootstrap\n'
