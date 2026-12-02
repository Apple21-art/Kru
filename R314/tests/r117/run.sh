#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r117.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
n=0
for f in tests/r117/fixtures/*.kru; do
  name=$(basename "$f" .kru)
  env -i PATH=/nonexistent "$PWD/kru" fast-build "$PWD/$f" "$work/$name.direct"
  "$work/$name.direct"
  env -i PATH=/nonexistent "$PWD/kru" build "$PWD/$f" "$work/$name.linked"
  "$work/$name.linked"
  ./kru typed-ssa "$f" "$work/$name.ssa"
  compiler/prebuilt/kru-ssa37.elf <"$work/$name.ssa" >"$work/$name.mir"
  compiler/prebuilt/kru-machine37.elf <"$work/$name.mir" >"$work/$name.replay"
  cmp "$work/$name.direct" "$work/$name.replay"
  chmod +x "$work/$name.replay"
  "$work/$name.replay"
  n=$((n+1))
done
cp "$work/pair_i64.direct" "$work/sentinel"
cp "$work/sentinel" "$work/reference"
neg=0
reject() {
  cat > "$work/bad.kru"
  if env -i PATH=/nonexistent "$PWD/kru" fast-build "$work/bad.kru" "$work/sentinel" >"$work/out" 2>"$work/err"; then
    echo 'R117 erroneously accepted invalid source' >&2; exit 1
  fi
  test ! -s "$work/out"
  test -s "$work/err"
  cmp "$work/sentinel" "$work/reference"
  neg=$((neg+1))
}
# Two-word value cannot be used as scalar or an arbitrary object.
reject <<'KRU'
struct Pair { a:i64,b:i64 }
fn f(p:Pair)->i64{ret p.a}
pub fn main()->i32{let p:=Pair{a:1i64,b:2i64};assert_equal(f(p.a),1i64);ret 0}
KRU
# Two-field struct is not implicitly ABI-equivalent to a different nominal type.
reject <<'KRU'
struct Pair { a:i64,b:i64 } struct Other { a:i64,b:i64 }
fn f(p:Pair)->i64{ret p.a}
pub fn main()->i32{let p:=Other{a:1i64,b:2i64};assert_equal(f(p),1i64);ret 0}
KRU
# The now-supported five-scalars + trailing pair stack case is tested in R118.
# R126: valid register-hole reclaim is now covered by tests/r126.

# R125: mixed-width two-eightbyte INTEGER args are now implemented.
# Their positive execution and fail-closed regressions live in tests/r125.
# R129 mixed-width INTEGER return is now valid; tested by tests/r129.

# Reject unsupported nested and by-reference aggregates.
reject <<'KRU'
struct Pair { a:i64,b:i64 }
fn f(p:Pair)->i64{ret p.a}
pub fn main()->i32{let p:=Pair{a:1i64,b:2i64};let r:=ref p;ret 0}
KRU
# Wrong arity must not trigger field flattening.
reject <<'KRU'
struct Pair { a:i64,b:i64 }
fn f(p:Pair)->i64{ret p.a}
pub fn main()->i32{let p:=Pair{a:1i64,b:2i64};assert_equal(f(p,p),1i64);ret 0}
KRU
# Three-field aggregate belongs to separate SysV classification work.
reject <<'KRU'
struct Triple { a:i64,b:i64,c:i64 }
fn f(p:Triple)->i64{ret p.a}
pub fn main()->i32{ret 0}
KRU
printf 'R117 PASS: %s positives x direct/linked/SSA replay; %s atomic rejection gates\n' "$n" "$neg"
