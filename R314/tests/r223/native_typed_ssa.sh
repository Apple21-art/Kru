#!/bin/sh
# R223 typed value-SSA/PHI export. Tests are allowed to use Python as an
# independent DEVELOPMENT-ONLY oracle; compiler/driver/ELF are assembly.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
cd "$ROOT"
BIN=${KRU_R223_BIN:-"$ROOT/kru-wide180"}
DRIVER=${KRU_R223_DRIVER:-"$ROOT/kru"}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
n=0
fail(){ echo "R223 typed SSA FAIL: $*" >&2; exit 1; }
for spec in \
 tests/r218/chain_fp.kru \
 tests/r218/sqrt_exact.kru \
 tests/r218/linux_syscall6.kru \
 tests/r214/for_continue.kru \
 tests/r214/while_break_continue.kru \
 tests/r214/outer_scope_survives_break.kru \
 tests/r214/own_loop.kru \
 tests/r215/basic.kru \
 tests/r216/local_move.kru \
 tests/r217/basic.kru \
 tests/r217/two_owners_mixed16.kru \
 tests/r219/fd_loop.kru \
 tests/r219/roundtrip.kru \
 tests/r223/duplicate_successor.kru; do
  for mode in opt baseline; do
    flag=''
    [ "$mode" = baseline ] && flag='--baseline'
    rm -f "$T/ir" "$T/ssa" "$T/ssa2" "$T/raw_ssa" "$T/elf" "$T/elf2" "$T/ssa_elf"
    "$BIN" "$spec" "$T/ir" --emit-ir $flag || fail "IR $spec/$mode"
    "$BIN" "$spec" "$T/ssa" --emit-ssa $flag || fail "SSA $spec/$mode"
    "$BIN" "$T/ir" "$T/raw_ssa" --emit-ssa $flag || fail "SSA raw $spec/$mode"
    cmp -s "$T/ssa" "$T/raw_ssa" || fail "SSA raw/source differs $spec/$mode"
    "$BIN" "$spec" "$T/ssa2" --emit-ssa $flag || fail "SSA deterministic $spec/$mode"
    cmp -s "$T/ssa" "$T/ssa2" || fail "SSA nondeterministic $spec/$mode"
    python3 tests/r223/ssa_oracle.py "$T/ir" "$T/ssa" > "$T/oracle.log" || {
      cat "$T/oracle.log" >&2
      fail "SSA graph oracle $spec/$mode"
    }
    "$BIN" "$spec" "$T/elf" --legacy $flag || fail "ELF source $spec/$mode"
    "$BIN" "$T/ir" "$T/elf2" --scalar-loops $flag || fail "ELF imported IR $spec/$mode"
    cmp -s "$T/elf" "$T/elf2" || fail "ELF source/IR differs $spec/$mode"
    "$BIN" "$spec" "$T/ssa_elf" --ssa-verify $flag || fail "SSA-verified ELF $spec/$mode"
    cmp -s "$T/ssa_elf" "$T/elf" || fail "SSA proof changed native output $spec/$mode"
    n=$((n+10))
  done
done
"$DRIVER" emit-ssa tests/r214/for_continue.kru "$T/public.ssa" || fail 'public SSA export'
"$BIN" tests/r214/for_continue.kru "$T/direct.ssa" --emit-ssa || fail 'direct SSA export'
cmp -s "$T/public.ssa" "$T/direct.ssa" || fail 'public/direct SSA mismatch'
"$DRIVER" help | grep -q 'emit-ssa' || fail 'driver help missing SSA'
"$DRIVER" ssa-build tests/r214/for_continue.kru "$T/public_ssa.elf" || fail 'public SSA-proven build'
"$BIN" tests/r214/for_continue.kru "$T/direct_ssa.elf" --ssa-verify || fail 'native SSA-proven build'
cmp -s "$T/public_ssa.elf" "$T/direct_ssa.elf" || fail 'public SSA-proven ELF parity'
n=$((n+6))
# File modes and safe no-overwrite operation.
for mask in 022 077; do
  rm -f "$T/mode.ssa"
  (umask "$mask"; "$BIN" tests/r218/chain_fp.kru "$T/mode.ssa" --emit-ssa) || fail 'SSA permissions'
  if [ "$mask" = 022 ]; then want=644; else want=600; fi
  [ "$(stat -c %a "$T/mode.ssa")" = "$want" ] || fail 'SSA should never be executable'
  n=$((n+2))
done
printf 'do not overwrite\n' > "$T/existing.ssa"
if "$BIN" tests/r218/chain_fp.kru "$T/existing.ssa" --emit-ssa >/dev/null 2>&1; then fail 'SSA overwrote file'; fi
[ "$(cat "$T/existing.ssa")" = 'do not overwrite' ] || fail 'SSA damaged existing file'
n=$((n+2))
for modes in '--emit-ssa --check' '--emit-ssa --debug' '--emit-ir --emit-ssa' '--emit-ssa --emit-ir' '--ssa-verify --check' '--ssa-verify --debug'; do
  rm -f "$T/rejected"
  if "$BIN" tests/r218/chain_fp.kru "$T/rejected" $modes >/dev/null 2>&1; then fail 'SSA accepted incompatible flags'; fi
  [ ! -e "$T/rejected" ] || fail 'SSA published despite incompatible flags'
  n=$((n+2))
done
for bad in tests/r216/reject_moved_from.kru tests/r219/raw_bad_count_type.raw; do
  rm -f "$T/rejected"
  if "$BIN" "$bad" "$T/rejected" --emit-ssa >/dev/null 2>&1; then fail "SSA accepted invalid $bad"; fi
  [ ! -e "$T/rejected" ] || fail 'SSA published invalid input'
  n=$((n+2))
  rm -f "$T/rejected_verify"
  if "$BIN" "$bad" "$T/rejected_verify" --ssa-verify >/dev/null 2>&1; then fail "SSA-verified ELF accepted invalid $bad"; fi
  [ ! -e "$T/rejected_verify" ] || fail 'SSA verifier published invalid ELF'
  n=$((n+2))
done
# 5,300 assignments exceed R209's old function-record ceiling.
awk 'BEGIN {print "fn main()->i32 {var x:i32=0;"; for(i=0;i<5300;i++)print "x=x+1;";print "ret x;}"}' >"$T/large.kru"
"$BIN" "$T/large.kru" "$T/large.ssa" --emit-ssa || fail 'large SSA export'
[ "$(wc -c < "$T/large.ssa")" -gt 250000 ] || fail 'large SSA suspiciously truncated'
"$BIN" "$T/large.kru" "$T/large.elf" --ssa-verify || fail 'large source compile'
set +e
"$T/large.elf" >/dev/null
rc=$?
set -e
[ "$rc" -eq 180 ] || fail "large source execution ($rc)"
n=$((n+3))
printf 'R223 typed SSA graph, PHI-loop oracle, CLI and compatibility: %s checks passed\n' "$n"
