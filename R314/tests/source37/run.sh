#!/usr/bin/env bash
# R37 source semantic tests; runtime reconstruction invokes only native R0/R2.
set -euo pipefail
cd "$(dirname "$0")/../.."
scratch=$(mktemp -d build/.source37-test.XXXXXXXX)
trap 'rm -rf -- "$scratch"' EXIT
fail() { printf 'R37 SOURCE FAIL: %s\n' "$*" >&2; exit 1; }
status() { local rc; set +e; "$@" >/dev/null 2>&1; rc=$?; set -e; printf '%d' "$rc"; }
if [[ -z ${FRONT:-} ]]; then
 ./kru seed-build compiler/frontend/source37.elf.hex "$scratch/r0.elf" >/dev/null
 ./kru image-build compiler/frontend/source37.bundle.hex "$scratch/r2.elf" >/dev/null
 cmp "$scratch/r0.elf" "$scratch/r2.elf"
 FRONT="$scratch/r2.elf"
fi
cat > "$scratch/scopes.kru" <<'KRU'
fn fact(n: i32) -> i32 {
 if n < 2 { ret 1; } else { ret n * fact(n - 1); }
}
pub fn main() -> i32 {
 var x: i32 := 7;
 var sum := 0;
 { let x := 11; sum = x; }
 while sum < 20 { var x := 2; sum = sum + x; }
 if sum == 21 { let x := 3; sum = sum + x; } else { sum = 99; }
 let x := x + 1;
 ret x + sum + fact(3);
}
KRU
"$FRONT" < "$scratch/scopes.kru" > "$scratch/scopes.hir" || fail 'nested/same-scope shadowing or recursion rejected'
[[ $(head -c8 "$scratch/scopes.hir") == KRHIR037 ]] || fail 'HIR magic'
# Backend-independent frontend protocol sanity; backend consumes equivalent records.
printf KRMACH31 > "$scratch/scopes.kmach"
dd if="$scratch/scopes.hir" bs=1 skip=8 status=none >> "$scratch/scopes.kmach"
./kru machine-build "$scratch/scopes.kmach" "$scratch/scopes.elf"
[[ $(status "$scratch/scopes.elf") == 38 ]] || fail 'binding restoration/shadowing runtime'
cat > "$scratch/range.kru" <<'KRU'
pub fn main() -> i32 { let lo := -2147483648; let hi := 2147483647; ret lo + hi + 2; }
KRU
"$FRONT" < "$scratch/range.kru" > "$scratch/range.hir" || fail 'signed i32 range rejected'
printf KRMACH31 > "$scratch/range.kmach"
dd if="$scratch/range.hir" bs=1 skip=8 status=none >> "$scratch/range.kmach"
./kru machine-build "$scratch/range.kmach" "$scratch/range.elf"
[[ $(status "$scratch/range.elf") == 1 ]] || fail 'signed i32 literal boundary runtime'
# Same-scope shadows see the previous binding in the initializer; contextual
# names remain legal outside methods and traits.
cat > "$scratch/context.kru" <<'KRU'
pub fn main() -> i32 {
 var self := 2; let Self := 4; let component := 6;
 var self := self + Self; self = self + component;
 { var self := 99; self = self + 1; }
 ret self;
}
KRU
"$FRONT" < "$scratch/context.kru" > "$scratch/context.hir" || fail 'contextual names/same-scope initialization'
printf KRMACH31 > "$scratch/context.kmach"
dd if="$scratch/context.hir" bs=1 skip=8 status=none >> "$scratch/context.kmach"
./kru machine-build "$scratch/context.kmach" "$scratch/context.elf"
[[ $(status "$scratch/context.elf") == 12 ]] || fail 'same-scope mutable shadow runtime'
cat > "$scratch/control.kru" <<'KRU'
fn explode() -> i32 { ret explode(); }
pub fn main() -> i32 {
 var x := 0; var total := 0;
 while x < 8 {
  x = x + 1;
  if x == 2 { continue; }
  if x == 5 { break; }
  total = total + x;
 }
 if true || explode() { total = total + 1; }
 if false && explode() { total = 99; }
 if !false && !(3 > 4) { total = total + 2; }
 ret total;
}
KRU
"$FRONT" < "$scratch/control.kru" > "$scratch/control.hir" || fail 'short-circuit logical or loop exits rejected'
printf KRMACH31 > "$scratch/control.kmach"
dd if="$scratch/control.hir" bs=1 skip=8 status=none >> "$scratch/control.kmach"
./kru machine-build "$scratch/control.kmach" "$scratch/control.elf"
[[ $(status "$scratch/control.elf") == 11 ]] || fail 'short-circuit logic or break/continue runtime'
cat > "$scratch/argc.kru" <<'KRU'
pub fn main() -> i32 { ret argc() + 10; }
KRU
"$FRONT" < "$scratch/argc.kru" > "$scratch/argc.hir" || fail 'startup argc builtin rejected'
printf KRMACH31 > "$scratch/argc.kmach"
dd if="$scratch/argc.hir" bs=1 skip=8 status=none >> "$scratch/argc.kmach"
./kru machine-build "$scratch/argc.kmach" "$scratch/argc.elf"
[[ $(status "$scratch/argc.elf") == 11 ]] || fail 'startup argc one'
[[ $(status "$scratch/argc.elf" a b) == 13 ]] || fail 'startup argc three'
cat > "$scratch/twelve.kru" <<'KRU'
fn sum12(a: i32, b: i32, c: i32, d: i32, e: i32, f: i32,
         g: i32, h: i32, i: i32, j: i32, k: i32, l: i32) -> i32 {
 ret a+b+c+d+e+f+g+h+i+j+k+l;
}
pub fn main() -> i32 { ret sum12(1,2,3,4,5,6,7,8,9,10,11,12); }
KRU
"$FRONT" < "$scratch/twelve.kru" > "$scratch/twelve.hir" || fail '12-argument call rejected'
printf KRMACH31 > "$scratch/twelve.kmach"
dd if="$scratch/twelve.hir" bs=1 skip=8 status=none >> "$scratch/twelve.kmach"
./kru machine-build "$scratch/twelve.kmach" "$scratch/twelve.elf"
[[ $(status "$scratch/twelve.elf") == 78 ]] || fail '12-argument ABI runtime'
# R40 raises the historic R37 8 KiB source limit; exact 16 MiB bound has a dedicated capacity test.
printf 'pub fn main() -> i32 { ret 1; }' > "$scratch/bound.kru"
bytes=$(wc -c < "$scratch/bound.kru")
printf '%*s' "$((8192-bytes))" '' >> "$scratch/bound.kru"
"$FRONT" < "$scratch/bound.kru" > "$scratch/bound.hir" || fail '8192-byte source rejected'
printf ' ' >> "$scratch/bound.kru"
"$FRONT" < "$scratch/bound.kru" > "$scratch/above-old-bound.hir" || fail '8193-byte source rejected by new reader'
[[ -s "$scratch/above-old-bound.hir" ]] || fail '8193-byte source did not produce HIR'
checks=0
for bad in \
 'pub fn main() -> i32 { { var gone := 4; } ret gone; }' \
 'pub fn main() -> i32 { if 1 { var gone := 4; } ret gone; }' \
 'pub fn main() -> i32 { while 0 { var gone := 4; } ret gone; }' \
 'pub fn main() -> i32 { let x := 1; x = 2; ret x; }' \
 'pub fn main() -> i32 { var x := 1; { let x := 2; x = 3; } ret x; }' \
 'fn f(x: i32, x: i32) -> i32 { ret x; } pub fn main() -> i32 { ret f(1,2); }' \
 'pub fn main() -> i32 { var if := 1; ret if; }' \
 'fn while() -> i32 { ret 1; } pub fn main() -> i32 { ret while(); }' \
 'fn f(ret: i32) -> i32 { ret ret; } pub fn main() -> i32 { ret f(1); }' \
 'pub fn main() -> void { ret 1; }' \
 'pub fn main() -> i32 { ret 2147483648; }' \
 'pub fn main() -> i32 { ret -2147483649; }' \
 'pub fn main() -> i32 { ret 99999999999999999999999999999999; }' \
 'pub fn main() -> i32 { if 1 { ret 3; } }' \
 'pub fn main() -> i32 { while 1 { ret 3; } }' \
 'pub fn main() -> i32 { break; ret 1; }' \
 'pub fn main() -> i32 { continue; ret 1; }' \
 'pub fn main() -> i32 { ret missing; }' \
 'pub fn main() -> i32 { ret 1; } pub fn main() -> i32 { ret 2; }' \
 'pub fn main() -> i32 { ret 1 ret 2 }'; do
 printf '%s\n' "$bad" > "$scratch/bad.kru"
 if "$FRONT" < "$scratch/bad.kru" > "$scratch/bad.hir"; then fail "accepted: $bad"; fi
 [[ ! -s "$scratch/bad.hir" ]] || fail 'rejected source published HIR bytes'
 ((checks+=1))
done
printf 'R37 SOURCE PASS: scopes, shadowing, immutable let, recursion, return paths, i32 boundaries; %d rejection checks\n' "$checks"
