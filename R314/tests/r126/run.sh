#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r126.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
count=0
for src in tests/r126/fixtures/*.kru; do
  name=${src##*/}; name=${name%.kru}
  env -i PATH=/nonexistent "$PWD/kru" fast-build "$PWD/$src" "$work/$name.direct"
  env -i PATH=/nonexistent "$PWD/kru" build "$PWD/$src" "$work/$name.linked"
  "$work/$name.direct"
  "$work/$name.linked"
  "$PWD/kru" typed-hir "$src" "$work/$name.hir"
  "$PWD/compiler/prebuilt/kru-ssa37.elf" < "$work/$name.hir" > "$work/$name.ssa"
  "$PWD/compiler/prebuilt/kru-ssa37.elf" < "$work/$name.ssa" > "$work/$name.mir"
  "$PWD/compiler/prebuilt/kru-machine37.elf" < "$work/$name.mir" > "$work/$name.replay"
  cmp "$work/$name.direct" "$work/$name.replay"
  chmod +x "$work/$name.replay"
  "$work/$name.replay"
  count=$((count+1))
done
cp "$work/reclaim_i64_pair.direct" "$work/sentinel"
cp "$work/sentinel" "$work/expected"
reject() {
 cat > "$work/invalid.kru"
 if env -i PATH=/nonexistent "$PWD/kru" fast-build "$work/invalid.kru" "$work/sentinel" > "$work/stdout" 2> "$work/stderr"; then
  printf 'R126 invalid source was accepted\n' >&2;exit 1
 fi
 test ! -s "$work/stdout" && test -s "$work/stderr"
 cmp "$work/sentinel" "$work/expected"
}
# Hole reclaim does not grant a struct the ABI of a mismatched nominal type.
reject <<'KRU'
struct P{x:i64,y:i64} struct Q{x:i64,y:i64}
fn f(a:i64,b:i64,c:i64,d:i64,e:i64,p:P,z:i64)->i64{ret z}
pub fn main()->i32{let p:=Q{x:1i64,y:2i64};let v:=f(1i64,2i64,3i64,4i64,5i64,p,6i64);ret 0}
KRU
# The hole claimant must still have the exact formal scalar width/sign.
reject <<'KRU'
struct P{x:i64,y:i64}
fn f(a:i64,b:i64,c:i64,d:i64,e:i64,p:P,z:i32)->i32{ret z}
pub fn main()->i32{let p:=P{x:1i64,y:2i64};let v:=f(1i64,2i64,3i64,4i64,5i64,p,6i64);ret 0}
KRU
# More than two INTEGER eightbytes is not a legal by-value argument yet.
reject <<'KRU'
struct P{x:i64,y:i64,w:i64}
fn f(a:i64,b:i64,c:i64,d:i64,e:i64,p:P,z:i64)->i64{ret z}
pub fn main()->i32{ret 0}
KRU
# R127 adds a one-eightbyte nominal register claimant; see tests/r127.
# R134: two-GPR source returns are supported since R128/R129. Exercise
# the formerly negative program and observe both fields, rather than waive it.
cat > "$work/promoted-return.kru" <<'KRU'
struct P{x:i32,y:u64}
fn make()->P{let p:=P{x:-1i32,y:18446744073709551615u64};ret p}
pub fn main()->i32{let p:=make();assert_equal(p.x,-1i32);assert_equal(p.y,18446744073709551615u64);ret 0}
KRU
for promoted_mode in fast-build build;do
  ./kru "$promoted_mode" "$work/promoted-return.kru" "$work/promoted-return.elf"
  "$work/promoted-return.elf"
done
python3 tests/r126/matrix.py
bash tests/r125/run.sh >/dev/null
bash tests/r118/run.sh >/dev/null
printf 'R126 PASS: %s native fixtures x direct/linked/replay, 128 layout matrix, 3 reject gates + executed two-GPR return, R125/R118 compatibility\n' "$count"
