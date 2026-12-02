#!/bin/sh
# R226: native dominator-tree proof, source-vs-typed provenance, effect edges.
# The untouched R225 compiler is pinned as the reference, not recompiled.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
cd "$ROOT"
BIN=${KRU_R226_BIN:-"$ROOT/kru-wide180"}
CLI=${KRU_R226_CLI:-"$ROOT/kru"}
REF="$ROOT/tests/r226/reference-r225-wide"
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
n=0
fail() { printf '%s\n' "R226 SSA proof FAILED: $*" >&2; exit 1; }
[ -x "$BIN" ] && [ -x "$REF" ] && [ -x "$CLI" ] || fail 'compiler, CLI, or reference missing'
for src in \
 tests/r223/phi_join.kru \
 tests/r223/phi_loop.kru \
 tests/r223/duplicate_successor.kru \
 tests/r224/same_branch_join.kru \
 tests/r224/different_branch_join.kru \
 tests/r224/nested_equal_join.kru \
 tests/r224/phi_arithmetic.kru \
 tests/r224/phi_comparison.kru \
 tests/r224/effects_between_joins.kru \
 tests/r214/own_loop.kru \
 tests/r217/two_owners_mixed16.kru \
 tests/r218/chain_fp.kru \
 tests/r218/linux_syscall6.kru \
 tests/r219/fd_loop.kru \
 tests/r219/roundtrip.kru; do
 for mode in normal baseline; do
  opt=''; [ "$mode" = baseline ] && opt='--baseline'
  rm -f "$T/new.elf" "$T/ref.elf" "$T/raw.ir" "$T/new.ssa" "$T/ref.ssa" "$T/repeated.ssa"
  "$REF" "$src" "$T/ref.elf" --ssa-effect-opt $opt || fail "R225 compile $src/$mode"
  "$BIN" "$src" "$T/new.elf" --ssa-effect-opt $opt || fail "R226 compile $src/$mode"
  cmp -s "$T/ref.elf" "$T/new.elf" || fail "changed native ELF $src/$mode"
  "$BIN" "$src" "$T/raw.ir" --emit-ir $opt || fail "typed source $src/$mode"
  "$BIN" "$src" /dev/null --ssa-check $opt || fail "source SSA proof $src/$mode"
  "$BIN" "$T/raw.ir" /dev/null --ssa-check $opt || fail "typed IR SSA proof $src/$mode"
  "$BIN" "$src" "$T/new.ssa" --ssa-effects $opt || fail "new effect SSA $src/$mode"
  "$REF" "$src" "$T/ref.ssa" --ssa-effects $opt || fail "old effect SSA $src/$mode"
  cmp -s "$T/new.ssa" "$T/ref.ssa" || fail "SSA encoding drift $src/$mode"
  "$BIN" "$src" "$T/repeated.ssa" --ssa-effects $opt || fail "repeat SSA $src/$mode"
  cmp -s "$T/new.ssa" "$T/repeated.ssa" || fail "nondeterministic SSA $src/$mode"
  set +e
  "$T/ref.elf" </dev/null >"$T/old.out" 2>"$T/old.err"; old=$?
  "$T/new.elf" </dev/null >"$T/new.out" 2>"$T/new.err"; new=$?
  set -e
  [ "$old" -eq "$new" ] || fail "runtime status drift $src/$mode"
  cmp -s "$T/old.out" "$T/new.out" || fail "stdout drift $src/$mode"
  cmp -s "$T/old.err" "$T/new.err" || fail "stderr drift $src/$mode"
  n=$((n+12))
 done
done
# Public command route, including no-publication behavior.
"$CLI" ssa-check tests/r223/phi_loop.kru || fail 'public source SSA check'
"$CLI" ssa-check tests/r219/fd_loop.kru --baseline || fail 'public baseline SSA check'
"$CLI" emit-ir tests/r223/phi_join.kru "$T/cli.ir" || fail 'CLI IR'
"$CLI" ssa-check "$T/cli.ir" || fail 'public typed SSA check'
[ ! -e "$T/no-output-from-check" ] || fail 'check unexpectedly published file'
"$BIN" tests/r223/phi_loop.kru "$T/no-output-from-check" --ssa-check || fail 'direct proof'
[ ! -e "$T/no-output-from-check" ] || fail 'direct proof published file'
n=$((n+6))
# Invalid programs rejected with no ELF/SSA artifact.
for bad in tests/r216/reject_moved_from.kru tests/r219/raw_bad_count_type.raw; do
 for flag in '--ssa-opt' '--ssa-effects' '--ssa-effect-opt' '--ssa-check'; do
  rm -f "$T/invalid"
  if "$BIN" "$bad" "$T/invalid" "$flag" >/dev/null 2>&1; then fail "invalid input accepted: $bad/$flag"; fi
  [ ! -e "$T/invalid" ] || fail "invalid input published output: $bad/$flag"
  n=$((n+2))
 done
done
# Stress the old 4095-record ceiling on a long straight-line function.
awk 'BEGIN { print "fn main()->i32 {var x:i32=0;"; for(i=0;i<5300;i++)print "x=x+1;"; print "ret x;}";}' > "$T/large.kru"
"$BIN" "$T/large.kru" /dev/null --ssa-check || fail 'long function SSA verification'
"$BIN" "$T/large.kru" "$T/large.elf" --ssa-effect-opt || fail 'long function native compilation'
set +e
"$T/large.elf" >/dev/null; rc=$?
set -e
[ "$rc" -eq 180 ] || fail 'long function exit result'
n=$((n+3))
# Deterministically generated control-flow with PHI joins and backedges.
seed=0
while [ "$seed" -lt 16 ]; do
 awk -v seed="$seed" 'BEGIN {
  s=seed*131+19; print "fn f(seed:i32)->i32 { var x:i32=seed; var i:i32=0; while i<3 {";
  for(j=0;j<18+seed;j++) {s=(s*71+37)%65521; v=1+s%97;
   if(j%3==0)print "if (x&1)==0 {x=x+"v";} else {x=x+"(j%9)";}";
   else if(j%3==1)print "if x>"(10+j%31)" {x=x^"v";} else {x=x-"(j%13)";}";
   else print "x=x+"v";";
  }
  print "i+=1;} ret x;}"; print "fn main()->i32 {ret f("(seed*17%63)");}";
 }' > "$T/random.kru"
 for opt in '' '--baseline'; do
  rm -f "$T/random-a.elf" "$T/random-b.elf"
  "$REF" "$T/random.kru" "$T/random-a.elf" --ssa-effect-opt $opt || fail "R225 random-$seed"
  "$BIN" "$T/random.kru" "$T/random-b.elf" --ssa-effect-opt $opt || fail "R226 random-$seed"
  cmp -s "$T/random-a.elf" "$T/random-b.elf" || fail "random binary mismatch seed=$seed"
  "$BIN" "$T/random.kru" /dev/null --ssa-check $opt || fail "random proof seed=$seed"
  set +e
  "$T/random-a.elf" >/dev/null; old=$?
  "$T/random-b.elf" >/dev/null; new=$?
  set -e
  [ "$old" -eq "$new" ] || fail "random result seed=$seed"
  n=$((n+5))
 done
 seed=$((seed+1))
done
printf 'R226 native SSA dominance/provenance: %s checks passed\n' "$n"
