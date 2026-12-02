#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r125.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
ok=0
for f in tests/r125/fixtures/*.kru; do
  name=${f##*/}; name=${name%.kru}
  env -i PATH=/nonexistent "$PWD/kru" fast-build "$PWD/$f" "$work/$name.fast"
  env -i PATH=/nonexistent "$PWD/kru" build "$PWD/$f" "$work/$name.linked"
  "$work/$name.fast"
  "$work/$name.linked"
  "$PWD/kru" typed-hir "$f" "$work/$name.hir"
  "$PWD/compiler/prebuilt/kru-ssa37.elf" < "$work/$name.hir" > "$work/$name.ssa"
  "$PWD/compiler/prebuilt/kru-ssa37.elf" < "$work/$name.ssa" > "$work/$name.mir"
  "$PWD/compiler/prebuilt/kru-machine37.elf" < "$work/$name.mir" > "$work/$name.replay"
  cmp "$work/$name.fast" "$work/$name.replay"
  chmod +x "$work/$name.replay"
  "$work/$name.replay"
  ok=$((ok+1))
done
# Rejected source never replaces a previously compiled executable.
cp "$work/mixed_low32_high64.fast" "$work/output"
cp "$work/output" "$work/expected"
rejected=0
reject() {
  cat > "$work/invalid.kru"
  if env -i PATH=/nonexistent "$PWD/kru" fast-build "$work/invalid.kru" "$work/output" >"$work/stdout" 2>"$work/stderr"; then
    printf 'R125 unexpectedly accepted invalid source (%s)\n' "$rejected" >&2
    exit 1
  fi
  test ! -s "$work/stdout" && test -s "$work/stderr"
  cmp "$work/output" "$work/expected"
  rejected=$((rejected+1))
}
# Nominal types do not become interchangeable because their layout matches.
reject <<'KRU'
struct A{x:i32,y:u64} struct B{x:i32,y:u64}
fn take(p:A)->u64{ret p.y}
pub fn main()->i32{let b:=B{x:1,y:2u64};let v:=take(b);ret 0}
KRU
# No implicit struct to scalar conversion.
reject <<'KRU'
struct A{x:i32,y:u64}
fn take(p:A)->u64{ret p.y}
pub fn main()->i32{let a:=A{x:1,y:2u64};let v:=take(a.x);ret 0}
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
# R126: valid register-hole reclaim is now covered by tests/r126.

# General >2 eightbyte memory aggregate still unsupported.
reject <<'KRU'
struct A{x:u64,y:u32,z:u64}
fn take(p:A)->u64{ret p.x}
pub fn main()->i32{ret 0}
KRU
# A malformed literal/field width must not be silently coerced.
reject <<'KRU'
struct A{x:u32,y:i64}
fn take(p:A)->i64{ret p.y}
pub fn main()->i32{let a:=A{x:1i64,y:2i64};let v:=take(a);ret 0}
KRU
# Existing packed aggregate ABI remains compatible.
bash tests/r120/run.sh >/dev/null
bash tests/r121/run.sh >/dev/null
bash tests/r117/run.sh >/dev/null
bash tests/r124/run.sh >/dev/null
python3 tests/r125/exhaustive_pairs.py
printf 'R125 PASS: %d mixed-width source fixtures x direct/linked/SSA replay; %d preserved-output reject gates; legacy R117/R120/R121/R124 compatibility\n' "$ok" "$rejected"
