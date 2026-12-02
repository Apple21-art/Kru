#!/bin/sh
# R217 checked native ownership transfer through function parameters.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
BIN=${KRU_R217_BIN:-$ROOT/kru-wide180}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
checks=0
fail(){ echo "R217 FAIL: $*" >&2; exit 1; }
for mode in opt debug baseline combined; do
 flags=''
 case "$mode" in debug) flags='--debug';; baseline) flags='--baseline';; combined) flags='--debug --baseline';; esac
 for fixture in basic:75 forward:55 loop_consume:120 two_owners_mixed16:81 early_return:83 param_shadow:39 nested_block:61 deferred_move:56 borrow_before_move:88 tail_recurse:94; do
  name=${fixture%:*}; expected=${fixture#*:}
  rm -f "$T/executable"
  "$BIN" "$ROOT/tests/r217/$name.kru" "$T/executable" $flags >"$T/compiler.out" 2>"$T/compiler.err" || fail "compile $name/$mode: $(cat "$T/compiler.err")"
  [ -x "$T/executable" ] || fail "no generated ELF for $name/$mode"
  checks=$((checks+2))
  set +e
  (ulimit -v 65536; "$T/executable" >"$T/out" 2>"$T/err")
  rc=$?
  set -e
  [ "$rc" -eq "$expected" ] || fail "runtime $name/$mode $rc != $expected"
  [ ! -s "$T/out" ] && [ ! -s "$T/err" ] || fail "unexpected runtime output $name/$mode"
  checks=$((checks+3))
 done
 for name in reject_borrowed_argument reject_borrow_move reject_use_after_move reject_double_move reject_nonbuffer_own reject_nested_outer_move reject_move_borrow_parameter reject_consume_into_borrowed reject_missing_second_move; do
  rm -f "$T/rejected"
  if "$BIN" "$ROOT/tests/r217/$name.kru" "$T/rejected" $flags >"$T/compiler.out" 2>"$T/compiler.err"; then
   fail "accepted invalid program $name/$mode"
  fi
  [ ! -e "$T/rejected" ] || fail "published executable after invalid program $name/$mode"
  checks=$((checks+2))
 done
done
printf 'R217 owned parameter native ABI, moves, cleanup and rejects: %s checks passed\n' "$checks"
