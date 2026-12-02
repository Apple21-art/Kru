#!/bin/sh
# R223 typed source/typed Machine -> native SSA graph; independent semantic oracle.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
BIN=${KRU_R223_BIN:-$ROOT/kru-wide180}
DRIVER=${KRU_R223_DRIVER:-$ROOT/kru}
REF=${KRU_R222_REF:-}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
n=0
fail(){ echo "R223 SSA regression FAIL: $*" >&2; exit 1; }
for f in \
 tests/r223/phi_join.kru tests/r223/phi_loop.kru \
 tests/r216/memory_pressure.kru tests/r217/loop_consume.kru \
 tests/r217/two_owners_mixed16.kru tests/r216/all_branches.kru \
 tests/r214/call_own_order.kru tests/r218/chain_fp.kru \
 tests/r218/sqrt_exact.kru tests/r218/linux_syscall6.kru \
 tests/r219/roundtrip.kru tests/r222/stack_probe_pressure.kru; do
 for mode in opt baseline; do
  flag=''; [ "$mode" = baseline ] && flag='--baseline'
  rm -f "$T"/*
  "$BIN" "$ROOT/$f" "$T/typed.krmach" --emit-ir $flag || fail "IR $f/$mode"
  "$BIN" "$ROOT/$f" "$T/src.krssa" --emit-ssa $flag || fail "source SSA $f/$mode"
  "$BIN" "$T/typed.krmach" "$T/bin.krssa" --emit-ssa $flag || fail "raw SSA $f/$mode"
  cmp -s "$T/src.krssa" "$T/bin.krssa" || fail "source/binary graph drift $f/$mode"
  "$BIN" "$ROOT/$f" "$T/second.krssa" $flag --emit-ssa || fail "repeat SSA $f/$mode"
  cmp -s "$T/src.krssa" "$T/second.krssa" || fail "nondeterministic graph $f/$mode"
  python3 "$ROOT/tests/r223/ssa_oracle.py" "$T/typed.krmach" "$T/src.krssa" > "$T/oracle.log" || fail "SSA oracle $f/$mode"
  "$BIN" "$ROOT/$f" "$T/program.elf" --legacy $flag || fail "native build $f/$mode"
  if [ -n "$REF" ]; then
    "$REF" "$ROOT/$f" "$T/reference.elf" $flag || fail "reference build $f/$mode"
    cmp -s "$T/program.elf" "$T/reference.elf" || fail "ELF changed $f/$mode"
  fi
  n=$((n+6))
 done
done
# End-to-end native public driver with exact pinned backend.
rm -f "$T"/*
"$DRIVER" emit-ssa "$ROOT/tests/r223/phi_join.kru" "$T/public.krssa" || fail 'driver emit-ssa'
"$BIN" "$ROOT/tests/r223/phi_join.kru" "$T/direct.krssa" --emit-ssa || fail 'direct emit-ssa'
cmp -s "$T/public.krssa" "$T/direct.krssa" || fail 'public-driver mismatch'
n=$((n+3))
# SSA does not participate in executable publication: the artifact is data.
for mask in 022 077; do
 rm -f "$T/data.krssa"
 (umask "$mask"; "$BIN" "$ROOT/tests/r223/phi_loop.kru" "$T/data.krssa" --emit-ssa) || fail 'SSA permissions test'
 [ "$mask" = 022 ] && want=644 || want=600
 [ "$(stat -c %a "$T/data.krssa")" = "$want" ] || fail 'incorrect SSA permissions'
 n=$((n+2))
done
# Invalid programs and flag combinations must never produce an output.
for bad in tests/r216/reject_moved_from.kru tests/r215/invalid_implicit_return.kru; do
 rm -f "$T/rejected"
 if "$BIN" "$ROOT/$bad" "$T/rejected" --emit-ssa >/dev/null 2>&1; then fail "accepted $bad"; fi
 [ ! -e "$T/rejected" ] || fail 'published rejected SSA'
 n=$((n+2))
done
for flags in '--emit-ssa --emit-ir' '--emit-ssa --check' '--emit-ssa --debug'; do
 rm -f "$T/rejected"
 if "$BIN" "$ROOT/tests/r223/phi_loop.kru" "$T/rejected" $flags >/dev/null 2>&1; then fail 'accepted incompatible modes'; fi
 [ ! -e "$T/rejected" ] || fail 'published conflicting SSA modes'
 n=$((n+2))
done
printf 'protected user content\n' > "$T/existing"
if "$BIN" "$ROOT/tests/r223/phi_loop.kru" "$T/existing" --emit-ssa >/dev/null 2>&1; then fail 'overwrote output'; fi
[ "$(cat "$T/existing")" = 'protected user content' ] || fail 'mutated existing output'
n=$((n+2))
# Deep straight-line value pressure: 760 separate live operands.
awk 'BEGIN {print "fn main()->i32 {";for(i=0;i<760;i++) print "let v"i":i32=getc();";print "var total:i32=0;";for(i=0;i<760;i++) print "total+=v"i";";print "ret total;";print "}";}' > "$T/pressure.kru"
"$BIN" "$T/pressure.kru" "$T/pressure.ir" --emit-ir || fail 'pressure IR'
"$BIN" "$T/pressure.ir" "$T/pressure.krssa" --emit-ssa || fail 'pressure SSA'
python3 "$ROOT/tests/r223/ssa_oracle.py" "$T/pressure.ir" "$T/pressure.krssa" >/dev/null || fail 'pressure oracle'
n=$((n+3))
printf 'R223 native typed SSA graph: %s checks passed\n' "$n"
