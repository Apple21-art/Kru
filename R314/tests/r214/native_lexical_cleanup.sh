#!/bin/sh
# Native source lowering: deterministic lexical owner cleanup across all exits.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
BIN=${KRU_R214_BIN:-"$ROOT/kru-wide180"}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
n=0
fail(){ echo "R214 FAIL: $*" >&2; exit 1; }
compile_run(){
  src=$1; expected=$2; mode=$3
  flags=''
  case "$mode" in debug) flags='--debug';; baseline) flags='--baseline';; combined) flags='--debug --baseline';; esac
  rm -f "$T/current.elf"
  "$BIN" "$ROOT/tests/r214/$src.kru" "$T/current.elf" $flags || fail "compile $src $mode"
  [ -x "$T/current.elf" ] || fail "missing executable $src $mode"
  set +e
  (ulimit -v 65536; "$T/current.elf" >"$T/stdout" 2>"$T/stderr")
  got=$?
  set -e
  [ "$got" -eq "$expected" ] || fail "runtime $src $mode: $got expected $expected"
  [ ! -s "$T/stderr" ] || fail "unexpected stderr $src $mode"
  [ ! -s "$T/stdout" ] || fail "unexpected stdout $src $mode"
  n=$((n+3))
}
# Positive/negative program behaviors are verified in all compiler configurations.
for mode in opt debug baseline combined; do
  compile_run return_value 91 "$mode"
  compile_run while_break_continue 168 "$mode"
  compile_run for_continue 115 "$mode"
  compile_run scope_nested 59 "$mode"
  compile_run old_alias_revoked 101 "$mode"
  compile_run double_release 101 "$mode"
  compile_run view_release 101 "$mode"
  compile_run outer_scope_survives_break 19 "$mode"
  compile_run return_stress 64 "$mode"
  compile_run loop_stress 64 "$mode"
  compile_run own_loop 133 "$mode"
  compile_run own_stress 0 "$mode"
  compile_run own_alias_escape 101 "$mode"
  compile_run call_lifo 4 "$mode"
  compile_run call_capture 7 "$mode"
  compile_run call_nested 20 "$mode"
  compile_run call_own_order 0 "$mode"
  compile_run call_revoked 0 "$mode"
  compile_run call_stress 0 "$mode"
  compile_run call_mixed16 77 "$mode"
  compile_run buffer_third_liveness 214 "$mode"
  # Zero-argument user cleanup must actually run, in strict reverse order.
  case "$mode" in opt) flags='';;debug) flags='--debug';;baseline) flags='--baseline';;combined) flags='--debug --baseline';; esac
  rm -f "$T/current.elf"
  "$BIN" "$ROOT/tests/r214/call_zero_arg_output.kru" "$T/current.elf" $flags || fail 'zero-arg deferred compile'
  set +e
  "$T/current.elf" > "$T/stdout" 2> "$T/stderr"
  rc=$?
  set -e
  [ "$rc" -eq 0 ] || fail 'zero-arg deferred return'
  [ "$(cat "$T/stdout")" = BA ] || fail 'deferred calls not in LIFO order'
  [ ! -s "$T/stderr" ] || fail 'deferred call stderr'
  n=$((n+4))
  # A return of a possibly revoked buffer is deliberately forbidden.
  for bad in wrong_type wrong_name wrong_arity missing_semicolon return_buffer own_not_owner own_is_view own_no_type own_wrong_type call_bad_type call_bad_arity call_unknown; do
    rm -f "$T/current.elf"
    if "$BIN" "$ROOT/tests/r214/$bad.kru" "$T/current.elf" >/dev/null 2>&1; then
      fail "accepted malformed $bad"
    fi
    [ ! -e "$T/current.elf" ] || fail "published malformed $bad"
    n=$((n+2))
  done
done
printf 'R214 lexical cleanup and escape guards: %s checks passed\n' "$n"
