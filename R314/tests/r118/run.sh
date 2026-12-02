#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
w=$(mktemp -d "${TMPDIR:-/tmp}/kru-r118.XXXXXXXX")
trap 'rm -rf "$w"' EXIT
positive=0
for file in tests/r118/fixtures/*.kru; do
  name=${file##*/}; name=${name%.kru}
  env -i PATH=/nonexistent "$PWD/kru" fast-build "$PWD/$file" "$w/$name.direct"
  "$w/$name.direct"
  env -i PATH=/nonexistent "$PWD/kru" build "$PWD/$file" "$w/$name.linked"
  "$w/$name.linked"
  ./kru typed-ssa "$file" "$w/$name.ssa"
  compiler/prebuilt/kru-ssa37.elf <"$w/$name.ssa" >"$w/$name.mir"
  compiler/prebuilt/kru-machine37.elf <"$w/$name.mir" >"$w/$name.replay"
  cmp "$w/$name.direct" "$w/$name.replay"
  chmod +x "$w/$name.replay"
  "$w/$name.replay"
  positive=$((positive+1))
done
cp "$w/stack_pair_signed.direct" "$w/sentinel"
cp "$w/sentinel" "$w/sentinel.expected"
negative=0
reject() {
  cat > "$w/bad.kru"
  if env -i PATH=/nonexistent "$PWD/kru" fast-build "$w/bad.kru" "$w/sentinel" >"$w/stdout" 2>"$w/stderr"; then
    echo 'R118 incorrectly accepted an invalid ABI program' >&2; exit 1
  fi
  test ! -s "$w/stdout" && test -s "$w/stderr"
  cmp "$w/sentinel" "$w/sentinel.expected"
  negative=$((negative+1))
}
# R126: valid register-hole reclaim is now covered by tests/r126.

# Total physical argument slots >12.
reject <<'KRU'
struct Pair { a:i64,b:i64 }
fn f(a:i64,b:i64,c:i64,d:i64,e:i64,g:i64,h:i64,i:i64,j:i64,k:i64,l:i64,p:Pair)->i64{ret p.a}
pub fn main()->i32{ret 0}
KRU
# R125 implements these mixed-width INTEGER-class args and covers their
# complete trailing-stack case in tests/r125/fixtures/mixed_stack.kru.
reject <<'KRU'
struct Triple { a:i64,b:i64,c:i64 }
fn f(a:i64,b:i64,c:i64,d:i64,e:i64,p:Triple)->i64{ret p.a}
pub fn main()->i32{ret 0}
KRU
# Nominal identity, not equal byte layout, determines argument type.
reject <<'KRU'
struct Pair { a:i64,b:i64 }
struct Other { a:i64,b:i64 }
fn f(a:i64,b:i64,c:i64,d:i64,e:i64,p:Pair)->i64{ret p.a}
pub fn main()->i32{let p:=Other{a:1i64,b:2i64};assert_equal(f(1i64,2i64,3i64,4i64,5i64,p),1i64);ret 0}
KRU
# Caller and callee must agree on exact arity.
reject <<'KRU'
struct Pair { a:i64,b:i64 }
fn f(a:i64,b:i64,c:i64,d:i64,e:i64,p:Pair)->i64{ret p.a}
pub fn main()->i32{let p:=Pair{a:1i64,b:2i64};assert_equal(f(1i64,2i64,3i64,4i64,p),1i64);ret 0}
KRU
# R129 mixed-width INTEGER return is now valid; tested by tests/r129.

printf 'R118 PASS: %d positives (direct, linked, typed SSA replay); %d rejection/preservation checks\n' "$positive" "$negative"
