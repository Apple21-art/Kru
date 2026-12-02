#!/bin/sh
# Test SSA copy/PHI representative identity with values NOT known constants.
# Contrast against untouched R225, requiring output parity and real codegen change.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
cd "$ROOT"
BIN=${KRU_R226_BIN:-"$ROOT/kru-wide180"}
REF="$ROOT/tests/r226/reference-r225-wide"
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
n=0
fail(){ echo "R226 identity FAIL: $*" >&2; exit 1; }
for src in tests/r226/same_join_dynamic_eq.kru tests/r226/same_join_dynamic_xor.kru tests/r226/same_join_dynamic_sub.kru tests/r226/different_join_guard.kru tests/r226/mutate_after_copy.kru tests/r226/loop_carried_guard.kru; do
 for flag in '' '--baseline'; do
  rm -f "$T/old.elf" "$T/new.elf" "$T/current-legacy.elf"
  "$REF" "$src" "$T/old.elf" --ssa-effect-opt $flag || fail "reference/$src"
  "$BIN" "$src" "$T/new.elf" --ssa-effect-opt $flag || fail "new/$src"
  "$BIN" "$src" "$T/current-legacy.elf" $flag || fail "legacy/$src"
  set +e
  "$T/old.elf" >"$T/oldout" 2>"$T/olderr"; a=$?
  "$T/new.elf" >"$T/newout" 2>"$T/newerr"; b=$?
  "$T/current-legacy.elf" >/dev/null 2>/dev/null; c=$?
  set -e
  [ "$a" = "$b" ] && [ "$a" = "$c" ] || fail "runtime status: $src/$flag $a/$b/$c"
  cmp -s "$T/oldout" "$T/newout" || fail 'stdout parity'
  cmp -s "$T/olderr" "$T/newerr" || fail 'stderr parity'
  case "$src" in
   *same_join_dynamic*)
    [ "$(wc -c < "$T/new.elf")" -lt "$(wc -c < "$T/old.elf")" ] || fail "missing SSA codegen win $src/$flag" ;;
   *)
    cmp -s "$T/new.elf" "$T/old.elf" || fail "unsafe optimization of unequal values $src/$flag" ;;
  esac
  n=$((n+7))
 done
done
printf 'R226 SSA-proven nonconstant identity codegen: %s checks passed\n' "$n"
