#!/bin/sh
# R224 true SSA-guided Machine lowering for safe scalar PHI constants.
# All compilation, graph validation and native codegen are assembly-only.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
cd "$ROOT"
WIDE=${KRU_R224_BIN:-"$ROOT/kru-wide180"}
REF=${KRU_R223_REFERENCE:-"$ROOT/tests/r224/reference-r223-wide"}
DRIVER=${KRU_R224_DRIVER:-"$ROOT/kru"}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
n=0
fail() { echo "R224 SSA lowering FAIL: $*" >&2; exit 1; }
[ -x "$REF" ] || fail "missing untouched R223 reference: $REF"
[ -x "$WIDE" ] || fail 'missing native wide compiler'
for src in \
 tests/r224/same_branch_join.kru \
 tests/r224/different_branch_join.kru \
 tests/r224/nested_equal_join.kru \
 tests/r224/effects_between_joins.kru \
 tests/r224/loop_phi.kru \
 tests/r224/mixed_abi.kru \
 tests/r224/phi_arithmetic.kru \
 tests/r224/phi_comparison.kru \
 tests/r223/phi_join.kru \
 tests/r223/phi_loop.kru \
 tests/r214/own_loop.kru \
 tests/r217/two_owners_mixed16.kru \
 tests/r218/chain_fp.kru \
 tests/r218/linux_syscall6.kru \
 tests/r219/roundtrip.kru \
 tests/r219/fd_loop.kru; do
 for mode in normal baseline; do
   flag=''; [ "$mode" = baseline ] && flag='--baseline'
   rm -f "$T/ref.elf" "$T/new.elf" "$T/ir" "$T/from_ir.elf"
   "$REF" "$src" "$T/ref.elf" $flag || fail "reference $src/$mode"
   "$WIDE" "$src" "$T/new.elf" --ssa-opt $flag || fail "SSA lowering $src/$mode"
   "$WIDE" "$src" "$T/ir" --emit-ir $flag || fail "typed IR $src/$mode"
   "$WIDE" "$T/ir" "$T/from_ir.elf" --ssa-opt $flag || fail "SSA from typed IR $src/$mode"
   cmp -s "$T/new.elf" "$T/from_ir.elf" || fail "source/IR native parity $src/$mode"
   # Exit status and observable output, including syscall effects, must match.
   set +e
   "$T/ref.elf" </dev/null >"$T/ref.stdout" 2>"$T/ref.stderr"; a=$?
   "$T/new.elf" </dev/null >"$T/new.stdout" 2>"$T/new.stderr"; b=$?
   set -e
   [ "$a" -eq "$b" ] || fail "exit status $src/$mode expected $a got $b"
   cmp -s "$T/ref.stdout" "$T/new.stdout" || fail "stdout $src/$mode"
   cmp -s "$T/ref.stderr" "$T/new.stderr" || fail "stderr $src/$mode"
   n=$((n+7))
   case "$src" in
    *same_branch_join*|*nested_equal_join*|*phi_arithmetic*|*phi_comparison*)
       [ "$(wc -c <"$T/new.elf")" -lt "$(wc -c <"$T/ref.elf")" ] || fail "SSA join did not lower $src/$mode"
       n=$((n+1)) ;;
    *different_branch_join*)
       cmp -s "$T/ref.elf" "$T/new.elf" || fail "different PHI improperly folded"
       n=$((n+1)) ;;
   esac
 done
done
# Public pinned driver must expose the opt-in SSA codegen path.
rm -f "$T/public.elf" "$T/direct.elf"
"$DRIVER" ssa-opt-build tests/r224/same_branch_join.kru "$T/public.elf" || fail 'driver SSA codegen'
"$WIDE" tests/r224/same_branch_join.kru "$T/direct.elf" --ssa-opt || fail 'direct SSA codegen'
cmp -s "$T/public.elf" "$T/direct.elf" || fail 'driver SSA codegen drift'
"$DRIVER" help | grep -q 'ssa-opt-build' || fail 'driver help'
n=$((n+3))
# Malformed IR, invalid owned-transfer source, and unsafe output operations.
for bad in tests/r216/reject_moved_from.kru tests/r219/raw_bad_count_type.raw; do
 rm -f "$T/bad.elf"
 if "$WIDE" "$bad" "$T/bad.elf" --ssa-opt >/dev/null 2>&1; then fail "accepted invalid input $bad"; fi
 [ ! -e "$T/bad.elf" ] || fail 'published invalid ELF'
 n=$((n+2))
done
for options in '--ssa-opt --debug' '--ssa-opt --check' '--ssa-opt --emit-ssa' '--ssa-opt --ssa-verify'; do
 rm -f "$T/bad.elf"
 if "$WIDE" tests/r224/same_branch_join.kru "$T/bad.elf" $options >/dev/null 2>&1; then fail "accepted incompatible $options"; fi
 [ ! -e "$T/bad.elf" ] || fail 'published incompatible ELF'
 n=$((n+2))
done
printf 'do not overwrite\n' > "$T/protected.elf"
if "$WIDE" tests/r224/same_branch_join.kru "$T/protected.elf" --ssa-opt >/dev/null 2>&1; then fail 'overwrote protected output'; fi
grep -q '^do not overwrite$' "$T/protected.elf" || fail 'damaged protected output'
n=$((n+2))
# Very long SSA graph: keep bounded analysis; no new register/record ceiling.
awk 'BEGIN{print "fn main()->i32 { var x:i32=0;";for(i=0;i<5300;i++)print "x=x+1;";print "ret x; }"}' >"$T/long.kru"
"$WIDE" "$T/long.kru" "$T/long.elf" --ssa-opt || fail 'long SSA-enabled codegen'
set +e
"$T/long.elf" >/dev/null; long_rc=$?
set -e
[ "$long_rc" -eq 180 ] || fail "long codegen returned $long_rc"
n=$((n+2))
echo "R224 native SSA-guided codegen: $n checks passed"
