#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r127.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
cases=0
for f in tests/r127/fixtures/*.kru; do
  name=${f##*/}; name=${name%.kru}
  env -i PATH=/nonexistent "$PWD/kru" fast-build "$PWD/$f" "$work/$name.fast"
  env -i PATH=/nonexistent "$PWD/kru" build "$PWD/$f" "$work/$name.linked"
  "$work/$name.fast"; "$work/$name.linked"
  "$PWD/kru" typed-hir "$f" "$work/$name.hir"
  "$PWD/compiler/prebuilt/kru-ssa37.elf" < "$work/$name.hir" > "$work/$name.ssa"
  "$PWD/compiler/prebuilt/kru-ssa37.elf" < "$work/$name.ssa" > "$work/$name.mir"
  "$PWD/compiler/prebuilt/kru-machine37.elf" < "$work/$name.mir" > "$work/$name.replay"
  cmp "$work/$name.fast" "$work/$name.replay"
  chmod +x "$work/$name.replay"
  "$work/$name.replay"
  cases=$((cases+1))
done
cp "$work/single_wrapper_hole.fast" "$work/sentinel"
cp "$work/sentinel" "$work/expected"
reject() {
  cat > "$work/invalid.kru"
  if env -i PATH=/nonexistent "$PWD/kru" fast-build "$work/invalid.kru" "$work/sentinel" > "$work/stdout" 2> "$work/stderr"; then
    echo 'R127 unexpectedly accepted invalid source' >&2; exit 1
  fi
  test ! -s "$work/stdout" && test -s "$work/stderr"
  cmp "$work/sentinel" "$work/expected"
}
# A nominal wrapper cannot masquerade as an identically laid-out struct.
reject <<'KRU'
struct P{x:i64,y:i64} struct Q{x:u64} struct W{x:u64}
fn f(a:i64,b:i64,c:i64,d:i64,e:i64,p:P,q:Q)->u64{ret q.x}
pub fn main()->i32{let p:=P{x:1i64,y:2i64};let w:=W{x:3u64};let v:=f(1i64,2i64,3i64,4i64,5i64,p,w);ret 0}
KRU
# No coercion from a packed nominal pair to a different packed pair.
reject <<'KRU'
struct P{x:i64,y:i64} struct Q{x:i32,y:u32} struct W{x:i32,y:u32}
fn f(a:i64,b:i64,c:i64,d:i64,e:i64,p:P,q:Q)->i32{ret q.x}
pub fn main()->i32{let p:=P{x:1i64,y:2i64};let w:=W{x:3,y:4u32};let v:=f(1i64,2i64,3i64,4i64,5i64,p,w);ret 0}
KRU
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
# No implicit wrapper-to-scalar or loss of source nominal identity.
reject <<'KRU'
struct P{x:i64,y:i64} struct Q{x:u64}
fn f(a:i64,b:i64,c:i64,d:i64,e:i64,p:P,q:Q)->u64{ret q.x}
pub fn main()->i32{let p:=P{x:1i64,y:2i64};let q:=Q{x:3u64};let v:=f(1i64,2i64,3i64,4i64,5i64,p,q.x);ret 0}
KRU
python3 tests/r127/matrix.py
bash tests/r126/run.sh >/dev/null
bash tests/r125/run.sh >/dev/null
bash tests/r124/run.sh >/dev/null
bash tests/r123/run.sh >/dev/null
bash tests/r121/run.sh >/dev/null
printf 'R127 PASS: %s fixtures x fast/linked/independent replay; 48 matrix cases; three fail-closed rejects + executed two-GPR return; R121/R123-R126 ABI compatibility\n' "$cases"
