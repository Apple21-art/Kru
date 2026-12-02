#!/bin/sh
# R216: CFG-total return proofs for owned buffers. Native ELF runtime tests.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
BIN=${KRU_R216_BIN:-$ROOT/kru-wide180}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
checks=0
fail(){ echo "R216 FAIL: $*" >&2; exit 1; }
for mode in opt debug baseline combined; do
 flags=''
 case "$mode" in debug) flags='--debug';; baseline) flags='--baseline';; combined) flags='--debug --baseline';; esac
 for fixture in all_branches:78 else_if:47 nested_branches:54 with_defer:56 memory_pressure:224 local_move:61 chain_moves:71 early_return_before_move:42 move_then_return:86 shadow_after_move:30; do
  name=${fixture%:*}; expected=${fixture#*:}
  rm -f "$T/code.elf"
  "$BIN" "$ROOT/tests/r216/$name.kru" "$T/code.elf" $flags >"$T/out" 2>"$T/err" || fail "compile $name/$mode: $(cat "$T/err")"
  [ -x "$T/code.elf" ] || fail "no ELF for $name/$mode"
  checks=$((checks+2))
  set +e
  (ulimit -v 65536; "$T/code.elf" >"$T/out" 2>"$T/err")
  rc=$?
  set -e
  [ "$rc" -eq "$expected" ] || fail "runtime $name/$mode ($rc != $expected)"
  [ ! -s "$T/out" ] && [ ! -s "$T/err" ] || fail "output $name/$mode"
  checks=$((checks+3))
 done
 for name in reject_missing_else reject_one_sided_else reject_incomplete_join reject_while_fallthrough reject_branch_cleanup reject_moved_from reject_move_twice reject_outer_move reject_borrow_move reject_moved_shadow; do
  rm -f "$T/bad.elf"
  if "$BIN" "$ROOT/tests/r216/$name.kru" "$T/bad.elf" $flags >"$T/out" 2>"$T/err"; then
   fail "accepted incomplete owner path $name/$mode"
  fi
  [ ! -e "$T/bad.elf" ] || fail "published executable after rejection $name/$mode"
  checks=$((checks+2))
 done
done
printf 'R216 all-path owned-return CFG: %s checks passed\n' "$checks"
