#!/usr/bin/env bash
# R110: production-native typed SSA CSE + demanded-value lowering and capacity
# diagnostics; no host C/C++ compiler, assembler, linker, Python, or runtime.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
w=$(mktemp -d "${TMPDIR:-/tmp}/kru-r110.XXXXXXXX")
trap 'rm -rf -- "$w"' EXIT
mkdir "$w/blocked"
for tool in cc gcc clang as ld nasm make python python3;do
  printf '#!/bin/sh\nexit 97\n' > "$w/blocked/$tool"
  chmod +x "$w/blocked/$tool"
done
export PATH="$w/blocked:$PATH"
for shape in cse dce;do
  src="tests/r110/fixtures/$shape.kru"
  ./kru typed-ssa "$src" "$w/$shape.ssa"
  compiler/prebuilt/kru-ssa37.elf < "$w/$shape.ssa" > "$w/$shape.default.mach"
  compiler/prebuilt/kru-ssa37.elf --experimental-ssa-cse < "$w/$shape.ssa" > "$w/$shape.cse.mach"
  cmp "$w/$shape.default.mach" "$w/$shape.cse.mach"
  ./kru machine-build "$w/$shape.default.mach" "$w/$shape.stage.elf"
  "$w/$shape.stage.elf"
  ./kru fast-build "$src" "$w/$shape.direct.elf"
  "$w/$shape.direct.elf"
  ./kru build "$src" "$w/$shape.linked.elf"
  "$w/$shape.linked.elf"
  KRU_FUSED=0 ./kru fast-build "$src" "$w/$shape.unfused.elf"
  "$w/$shape.unfused.elf"
  cmp "$w/$shape.direct.elf" "$w/$shape.unfused.elf"
done
cat > "$w/overflow.kru" <<'KRU'
fn f0()->i32 {ret 0}
fn f1()->i32 {ret 1}
fn f2()->i32 {ret 2}
fn f3()->i32 {ret 3}
fn f4()->i32 {ret 4}
fn f5()->i32 {ret 5}
fn f6()->i32 {ret 6}
fn f7()->i32 {ret 7}
fn f8()->i32 {ret 8}
fn f9()->i32 {ret 9}
fn f10()->i32 {ret 10}
fn f11()->i32 {ret 11}
fn f12()->i32 {ret 12}
fn f13()->i32 {ret 13}
fn f14()->i32 {ret 14}
fn f15()->i32 {ret 15}
fn f16()->i32 {ret 16}
fn f17()->i32 {ret 17}
fn f18()->i32 {ret 18}
fn f19()->i32 {ret 19}
fn f20()->i32 {ret 20}
fn f21()->i32 {ret 21}
fn f22()->i32 {ret 22}
fn f23()->i32 {ret 23}
fn f24()->i32 {ret 24}
fn f25()->i32 {ret 25}
fn f26()->i32 {ret 26}
fn f27()->i32 {ret 27}
fn f28()->i32 {ret 28}
fn f29()->i32 {ret 29}
fn f30()->i32 {ret 30}
fn f31()->i32 {ret 31}
fn f32()->i32 {ret 32}
pub fn main()->i32 {ret 0}
KRU
# R161 raises the program capacity to 256 while preserving atomic rejection.
function_max=256
for j in $(seq 33 255); do printf 'fn f%d()->i32 {ret %d}\n' "$j" "$j" >> "$w/overflow.kru"; done
if ./kru fast-build "$w/overflow.kru" "$w/should-not-exist" > "$w/rejected.stdout" 2> "$w/rejected.stderr";then
  echo 'R110 FAIL: function capacity accepted' >&2; exit 1
fi
grep -q "maximum $function_max functions" "$w/rejected.stderr"
test ! -s "$w/rejected.stdout"
test ! -e "$w/should-not-exist"
cat > "$w/overflow-params.kru" <<'KRU'
fn excessive(a:i32,b:i32,c:i32,d:i32,e:i32,f:i32,g:i32,h:i32,i:i32,j:i32,k:i32,l:i32,m:i32)->i32 {ret 0}
pub fn main()->i32 {ret 0}
KRU
if ./kru fast-build "$w/overflow-params.kru" "$w/should-not-exist" > "$w/rejected.stdout" 2> "$w/rejected.stderr"; then
  echo 'R110 FAIL: parameter capacity accepted' >&2; exit 1
fi
grep -q 'maximum 12 parameters' "$w/rejected.stderr"
test ! -e "$w/should-not-exist"
# Verify two additional independent capacity diagnostics and atomic failures.
{
 printf 'pub fn main()->i32 {\n'
 for k in $(seq 1 128);do printf 'loop { break }\n';done
 printf 'ret 0\n}\n'
} > "$w/ir-overflow.kru"
if ./kru fast-build "$w/ir-overflow.kru" "$w/should-not-exist" > "$w/rejected.stdout" 2> "$w/rejected.stderr"; then
  echo 'R110 FAIL: IR capacity accepted' >&2; exit 1
fi
grep -q 'maximum 511 IR instructions' "$w/rejected.stderr"
test ! -e "$w/should-not-exist"
{
 echo 'pub fn main()->i32 {'
 echo 'var x:i32:=0i32;'
 for k in $(seq 1 130);do echo 'x+=1i32;';done
 echo 'ret x}'
} > "$w/register-overflow.kru"
if ./kru fast-build "$w/register-overflow.kru" "$w/should-not-exist" > "$w/rejected.stdout" 2> "$w/rejected.stderr"; then
  echo 'R110 FAIL: register capacity accepted' >&2; exit 1
fi
grep -q 'maximum 254 virtual registers' "$w/rejected.stderr"
test ! -e "$w/should-not-exist"
# R110 native command driver: false substring "use" must not invoke Bash.
cat > "$w/scan.kru" <<'KRU'
// use nonexistent::module;
pub fn main()->i32 {
    let unused:=9
    assert_equal(unused,9)
    ret 0
}
KRU
env -i PATH=/nonexistent "$PWD/kru" fast-build "$w/scan.kru" "$w/scan.elf"
"$w/scan.elf"
env -i PATH=/nonexistent "$PWD/kru" build "$w/scan.kru" "$w/scan.linked.elf"
"$w/scan.linked.elf"
[[ $(./kru --version) == "Kru $(<VERSION) "* ]]
printf 'R110 PASS: pinned native SSA CSE+DCE, fused/unfused identical, direct/linked, capacity diagnostics, no host compiler\n'
