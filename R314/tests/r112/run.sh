#!/usr/bin/env bash
# R112 bounded runtime struct scalar-replacement and immutable lexical borrows.
# Native compilation must never ask for C/C++, Python, GNU as/ld or a VM.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
w=$(mktemp -d "${TMPDIR:-/tmp}/kru-r112.XXXXXXXX")
trap 'rm -rf -- "$w"' EXIT
# No system commands are available to the tested compiler itself. All shell
# orchestration below remains outside Kru's production compilation path.
for f in tests/r112/fixtures/*.kru;do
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
for f in tests/conformance/gaps/l3_runtime_aggregate.kru tests/conformance/gaps/l4_reference.kru;do
  name=${f##*/};name=${name%.kru}
  env -i PATH=/nonexistent "$PWD/kru" fast-build "$PWD/$f" "$w/$name"
  set +e
  "$w/$name"; got=$?
  set -e
  [[ $got -eq 42 ]] || { echo "R112 incorrect result for $f: $got" >&2;exit 1; }
done
# Invalid R6 programs and still-unimplemented features must fail closed and
# preserve pre-existing executable output. No partial HIR may be emitted.
./kru fast-build tests/r112/fixtures/borrow_scope.kru "$w/sentinel"
cp "$w/sentinel" "$w/reference"
reject() {
  cat > "$w/invalid.kru"
  if env -i PATH=/nonexistent "$PWD/kru" fast-build "$w/invalid.kru" "$w/sentinel" > "$w/invalid.out" 2> "$w/invalid.err";then
    echo 'R112 rejected fixture unexpectedly compiled' >&2;exit 1
  fi
  test ! -s "$w/invalid.out"
  cmp "$w/sentinel" "$w/reference"
}
reject <<'KRU'
pub fn main()->i32{var v:=40;let a:=ref v;v=41;ret a@}
KRU
reject <<'KRU'
pub fn main()->i32{var v:=40;let a:=ref v;v+=1;ret a@}
KRU
reject <<'KRU'
pub fn main()->i32{let v:=42;let a:=ref v;let b:=ref a;ret b@}
KRU
reject <<'KRU'
pub fn main()->i32{let v:=42;let a:=ref v;ret a}
KRU
reject <<'KRU'
struct P{x:i32,y:i32} pub fn main()->i32{let p:=P{x:20,x:22};ret p.x}
KRU
reject <<'KRU'
struct P{x:i32,y:i32} pub fn main()->i32{let p:=P{x:20};ret p.x}
KRU
reject <<'KRU'
struct P{x:i32,y:i32} pub fn main()->i32{let p:=P{x:20,z:22};ret p.x}
KRU
reject <<'KRU'
struct P{x:i32} pub fn main()->i32{let p:=P{x:42};ret p}
KRU
reject <<'KRU'
struct P{x:i32} pub fn main()->i32{let p:=P{x:42};let r:=ref p;ret r@}
KRU
# No false positive: references to a dead inner scope no longer lock owner.
./kru fast-build tests/r112/fixtures/borrow_scope.kru "$w/boundaries"
"$w/boundaries"
# Preserve honest failures for unsolved R6 aggregate ABI / reference-param /
# trait and string features (the conformance manifest tracks these separately).
for f in tests/conformance/gaps/l3_aggregate_abi.kru tests/conformance/gaps/l4_reference_parameter.kru tests/conformance/gaps/l5_trait.kru tests/conformance/gaps/l6_runtime_string.kru;do
  if ./kru fast-build "$f" "$w/unsupported" > "$w/gap.out" 2> "$w/gap.err";then
    echo "R112 scope drift: missing-feature case unexpectedly accepted: $f" >&2; exit 1
  fi
  test ! -s "$w/gap.out"
done
printf 'R112 PASS: 4 native positive fixtures, 2 formerly missing examples, 9 negative gates, 4 explicit remaining feature gaps; direct/linked/SSA replay\n'
