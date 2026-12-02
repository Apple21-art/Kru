#!/bin/sh
# R225 regression: native effect-token SSA, PHI, codegen, and CLI parity.
# Python oracle is test-only; no Python/C/LLVM runtime is used by Kru.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
cd "$ROOT"
WIDE=${KRU_R225_BIN:-"$ROOT/kru-wide180"}
CLI=${KRU_R225_DRIVER:-"$ROOT/kru"}
REF=${KRU_R224_REF:-"$ROOT/tests/r225/reference-r224-wide"}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
n=0
fail() { echo "R225 native effect SSA FAIL: $*" >&2; exit 1; }
[ -x "$WIDE" ] || fail 'missing native compiler'
[ -x "$CLI" ] || fail 'missing pinned native driver'
[ -x "$REF" ] || fail 'missing R224 reference'
for src in \
 tests/r223/phi_join.kru \
 tests/r223/phi_loop.kru \
 tests/r224/same_branch_join.kru \
 tests/r224/nested_equal_join.kru \
 tests/r224/phi_arithmetic.kru \
 tests/r224/phi_comparison.kru \
 tests/r224/different_branch_join.kru \
 tests/r224/effects_between_joins.kru \
 tests/r224/loop_phi.kru \
 tests/r217/two_owners_mixed16.kru \
 tests/r218/linux_syscall6.kru \
 tests/r219/fd_loop.kru; do
 for mode in normal baseline; do
   name=$(basename "$src" .kru)
   flag=''; [ "$mode" = baseline ] && flag='--baseline'
   for output in reference.elf current.elf effect.elf source.ssa typed.ssa plain.ssa plainref.ssa typed.ir; do rm -f "$T/$output"; done
   "$REF" "$src" "$T/reference.elf" --ssa-opt $flag || fail "R224 reference ELF $src/$mode"
   "$WIDE" "$src" "$T/current.elf" --ssa-opt $flag || fail "legacy SSA ELF $src/$mode"
   cmp -s "$T/reference.elf" "$T/current.elf" || fail "legacy SSA ELF binary drift $src/$mode"
   "$WIDE" "$src" "$T/effect.elf" --ssa-effect-opt $flag || fail "effect SSA native ELF $src/$mode"
   "$WIDE" "$src" "$T/typed.ir" --emit-ir $flag || fail "typed IR $src/$mode"
   "$WIDE" "$src" "$T/source.ssa" --ssa-effects $flag || fail "effect graph source $src/$mode"
   "$WIDE" "$T/typed.ir" "$T/typed.ssa" --ssa-effects $flag || fail "effect graph typed $src/$mode"
   cmp -s "$T/source.ssa" "$T/typed.ssa" || fail "source/typed effect graph mismatch $src/$mode"
   "$WIDE" "$src" "$T/plain.ssa" --emit-ssa $flag || fail "legacy SSA graph $src/$mode"
   "$REF" "$src" "$T/plainref.ssa" --emit-ssa $flag || fail "legacy SSA reference graph $src/$mode"
   cmp -s "$T/plain.ssa" "$T/plainref.ssa" || fail "KRSSA223 legacy graph drift $src/$mode"
   python3 tests/r225/effect_oracle.py "$T/typed.ir" "$T/source.ssa" >/dev/null || fail "independent effect proof $src/$mode"
   [ "$(od -An -tu1 -N1 "$T/source.ssa" | tr -d ' ')" -eq 75 ] || fail 'SSA binary format'
   [ ! -x "$T/source.ssa" ] || fail 'SSA data must not be executable'
   [ -x "$T/effect.elf" ] || fail 'ELF must be executable'
   set +e
   "$T/reference.elf" </dev/null >"$T/ref.stdout" 2>"$T/ref.stderr"; a=$?
   "$T/effect.elf" </dev/null >"$T/new.stdout" 2>"$T/new.stderr"; b=$?
   set -e
   [ "$a" -eq "$b" ] || fail "exit status mismatch $src/$mode: ref=$a new=$b"
   cmp -s "$T/ref.stdout" "$T/new.stdout" || fail "stdout mismatch $src/$mode"
   cmp -s "$T/ref.stderr" "$T/new.stderr" || fail "stderr mismatch $src/$mode"
   n=$((n+15))
 done
done
# The new public CLI routes to the same pinned native compiler.
"$CLI" emit-ssa-effects tests/r223/phi_join.kru "$T/cli.ssa" || fail 'public CLI export'
"$WIDE" tests/r223/phi_join.kru "$T/direct.ssa" --ssa-effects || fail 'native export'
cmp -s "$T/cli.ssa" "$T/direct.ssa" || fail 'public SSA export parity'
"$CLI" ssa-effect-opt-build tests/r224/phi_comparison.kru "$T/cli.elf" || fail 'public codegen'
"$WIDE" tests/r224/phi_comparison.kru "$T/direct.elf" --ssa-effect-opt || fail 'native codegen'
cmp -s "$T/cli.elf" "$T/direct.elf" || fail 'public ELF parity'
n=$((n+4))
# No-overwrite, incompatible modes, and invalid programs must fail closed.
printf 'guarded\n' >"$T/protected"
if "$WIDE" tests/r223/phi_join.kru "$T/protected" --ssa-effects >/dev/null 2>&1; then fail 'overwrote SSA data'; fi
grep -q '^guarded$' "$T/protected" || fail 'damaged protected data'
n=$((n+2))
for flags in '--ssa-effects --debug' '--ssa-effect-opt --debug' '--ssa-effects --check' '--ssa-effect-opt --emit-ir' '--ssa-effects --ssa-opt'; do
  rm -f "$T/invalid"
  if "$WIDE" tests/r223/phi_join.kru "$T/invalid" $flags >/dev/null 2>&1; then fail "accepted conflicting modes $flags"; fi
  [ ! -e "$T/invalid" ] || fail 'published incompatible output'
  n=$((n+2))
done
for bad in tests/r216/reject_moved_from.kru tests/r219/raw_bad_count_type.raw; do
 for mode in --ssa-effects --ssa-effect-opt; do
   rm -f "$T/invalid"
   if "$WIDE" "$bad" "$T/invalid" "$mode" >/dev/null 2>&1; then fail "accepted invalid $bad $mode"; fi
   [ ! -e "$T/invalid" ] || fail 'published invalid output'
   n=$((n+2))
 done
done
# Large source should retain its original supported record/value capacity.
awk 'BEGIN{print "fn main()->i32 { var x:i32=0;"; for(i=0;i<5300;i++)print "x=x+1;"; print "ret x; }"}' > "$T/large.kru"
"$WIDE" "$T/large.kru" "$T/large.ir" --emit-ir || fail 'large input IR'
"$WIDE" "$T/large.kru" "$T/large.ssa" --ssa-effects || fail 'large input effect SSA'
python3 tests/r225/effect_oracle.py "$T/large.ir" "$T/large.ssa" >/dev/null || fail 'large input oracle'
"$WIDE" "$T/large.kru" "$T/large.elf" --ssa-effect-opt || fail 'large input effect optimizer'
set +e
"$T/large.elf" >/dev/null 2>&1; rc=$?
set -e
[ "$rc" -eq 180 ] || fail "large program result=$rc"
n=$((n+4))
echo "R225 native effect SSA: $n checks passed"
