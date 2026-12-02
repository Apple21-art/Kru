#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
w=$(mktemp -d "${TMPDIR:-/tmp}/kru-r121.XXXXXXXX")
trap 'rm -rf "$w"' EXIT
ok=0
for f in tests/r121/fixtures/*.kru; do
  name=${f##*/};name=${name%.kru}
  env -i PATH=/nonexistent "$PWD/kru" fast-build "$PWD/$f" "$w/$name.direct"
  env -i PATH=/nonexistent "$PWD/kru" build "$PWD/$f" "$w/$name.linked"
  "$w/$name.direct";"$w/$name.linked"
  ./kru typed-ssa "$f" "$w/$name.ssa"
  compiler/prebuilt/kru-ssa37.elf < "$w/$name.ssa" > "$w/$name.mir"
  compiler/prebuilt/kru-machine37.elf < "$w/$name.mir" > "$w/$name.replay"
  cmp "$w/$name.direct" "$w/$name.replay"
  ok=$((ok+1))
done
cp "$w/return_packed.direct" "$w/output";cp "$w/output" "$w/expected"
no=0
reject(){
 cat > "$w/invalid.kru"
 if env -i PATH=/nonexistent "$PWD/kru" fast-build "$w/invalid.kru" "$w/output" >"$w/stdout" 2>"$w/stderr";then
    echo "Unexpectedly accepted invalid source" >&2;exit 1
 fi
 test ! -s "$w/stdout" && test -s "$w/stderr"
 cmp "$w/output" "$w/expected"
 no=$((no+1))
}
reject <<'KRU'
struct A{x:i32,y:u32}
struct B{x:i32,y:u32}
fn make()->A{let b:=B{x:1,y:2u32};ret b}
pub fn main()->i32{ret 0}
KRU
reject <<'KRU'
struct A{x:i32,y:u32}
fn make()->A{ret 7}
pub fn main()->i32{ret 0}
KRU
reject <<'KRU'
struct A{x:i32,y:u32}
fn make()->A{let a:=A{x:1,y:2u32};ret a}
pub fn main()->i32{let n:i64:=make();ret 0}
KRU
reject <<'KRU'
struct A{x:i32,y:u32}
fn make()->A{let a:=A{x:1,y:2u32};ret a}
pub fn main()->i32{ret make()}
KRU
# R129: mixed-width two-GPR return is now valid and covered by tests/r129.

reject <<'KRU'
struct A{x:i32,y:u32}
fn make()->A{let a:=A{x:1,y:2u32};ret a}
pub fn main()->i32{ret make().z}
KRU
reject <<'KRU'
struct A{x:i32,y:u32}
struct B{x:i32,y:u32}
fn make()->A{let a:=A{x:1,y:2u32};ret a}
fn take(b:B)->i32{ret b.x}
pub fn main()->i32{ret take(make())}
KRU
reject <<'KRU'
struct A{x:i32,y:u32}
fn make()->A{let a:=A{x:1,y:2u32};ret a}
fn take(x:i64)->i64{ret x}
pub fn main()->i32{let a:=take(make());ret 0}
KRU
printf 'R121 PASS: %d positive direct/linked/SSA-byte-parity; %d negative rejection/output-preservation; bootstrap\n' "$ok" "$no"
