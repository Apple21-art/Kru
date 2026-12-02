#!/bin/sh
# R215 native ownership transfer/return contract and invalid escape stress.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
BIN=${KRU_R215_BIN:-$ROOT/kru-wide180}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
n=0
fail(){ echo "R215 FAIL: $*" >&2; exit 1; }
for mode in opt debug baseline combined; do
 flags=''
 case "$mode" in debug) flags='--debug';; baseline) flags='--baseline';; combined) flags='--debug --baseline';; esac
 for fixture in basic:73 forward:51 branch:81 loop_transfer:124 unrelated_cleanup:36 repeat_transfer:90 zero_owner:0 owned_shadow:54 revoked_alias:101 revoke_inside:101 defer_revokes:101; do
  name=${fixture%:*}; expect=${fixture#*:}
  rm -f "$T/executable.elf"
  "$BIN" "$ROOT/tests/r215/$name.kru" "$T/executable.elf" $flags >/dev/null 2>"$T/compile.err" || fail "compile $name $mode: $(cat "$T/compile.err")"
  n=$((n+1))
  set +e
  (ulimit -v 65536; "$T/executable.elf" >"$T/stdout" 2>"$T/stderr")
  rc=$?
  set -e
  [ "$rc" -eq "$expect" ] || fail "result $name $mode: $rc != $expect"
  [ ! -s "$T/stdout" ] && [ ! -s "$T/stderr" ] || fail "unexpected output $name $mode"
  n=$((n+3))
 done
 for name in invalid_nonowner_move invalid_plain_return invalid_missing_return invalid_owned_nonbuffer invalid_owned_main invalid_view_adoption invalid_move_argument invalid_owned_call_in_int invalid_missing_owner_type invalid_own_arg invalid_implicit_return; do
  rm -f "$T/reject.elf"
  if "$BIN" "$ROOT/tests/r215/$name.kru" "$T/reject.elf" $flags >/dev/null 2>"$T/error"; then fail "accepted invalid $name $mode"; fi
  [ ! -e "$T/reject.elf" ] || fail "published $name $mode after error"
  n=$((n+2))
 done
done
printf 'R215 native owned return contracts, borrow escape guards and live-owner traps: %s checks passed\n' "$n"
