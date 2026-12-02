#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
w=$(mktemp -d "${TMPDIR:-/tmp}/kru-r120.XXXXXXXX")
trap 'rm -rf "$w"' EXIT
positive=0
for file in tests/r120/fixtures/*.kru; do
  stem=${file##*/}; stem=${stem%.kru}
  env -i PATH=/nonexistent "$PWD/kru" fast-build "$PWD/$file" "$w/$stem.direct"
  "$w/$stem.direct" || { status=$?; [[ $stem = codex_pair_i32 && $status = 42 ]] || exit 1; }
  env -i PATH=/nonexistent "$PWD/kru" build "$PWD/$file" "$w/$stem.linked"
  "$w/$stem.linked" || { status=$?; [[ $stem = codex_pair_i32 && $status = 42 ]] || exit 1; }
  ./kru typed-ssa "$file" "$w/$stem.ssa"
  compiler/prebuilt/kru-ssa37.elf < "$w/$stem.ssa" > "$w/$stem.mach"
  compiler/prebuilt/kru-machine37.elf < "$w/$stem.mach" > "$w/$stem.replay"
  cmp "$w/$stem.direct" "$w/$stem.replay"
  positive=$((positive+1))
done
cp "$w/signed.direct" "$w/sentinel"; cp "$w/sentinel" "$w/expected"
negative=0
reject() {
  cat > "$w/negative.kru"
  if env -i PATH=/nonexistent "$PWD/kru" fast-build "$w/negative.kru" "$w/sentinel" > "$w/out" 2> "$w/err";then
    echo 'R120 incorrectly accepted invalid aggregate ABI source' >&2; exit 1
  fi
  test ! -s "$w/out" && test -s "$w/err"
  cmp "$w/sentinel" "$w/expected"
  negative=$((negative+1))
}
reject <<'KRU'
struct Pair {a:i32,b:i32}
struct Other {a:i32,b:i32}
fn get(p:Pair)->i32 {ret p.a}
pub fn main()->i32{let q:=Other{a:1,b:2};ret get(q)}
KRU
reject <<'KRU'
struct Pair {a:i32,b:i32}
fn get(p:Pair)->i32{ret p.a}
pub fn main()->i32{let p:=Pair{a:1,b:2};ret get(p,p)}
KRU
# R125 accepts mixed-width two-field INTEGER arguments; tested in tests/r125.
# R129 mixed-width INTEGER return is now valid; tested by tests/r129.

reject <<'KRU'
struct Pair {a:i32,b:i32,c:i32}
fn get(p:Pair)->i32{ret p.a}
pub fn main()->i32{ret 0}
KRU
printf 'R120 PASS: %d positive native direct/linked/SSA parity; %d negative preserve-output checks; R0/R2 bootstrap\n' "$positive" "$negative"
