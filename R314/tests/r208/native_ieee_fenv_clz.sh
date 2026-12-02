#!/bin/sh
# Native R208 end-to-end gate: exact f64 bit stepping/order, fenv MXCSR,
# CLZ zero contracts, strict source/typed Machine rejection, all four modes.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
BIN=${KRU_R208_BIN:-"$ROOT/kru-wide180"}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
n=0
fail(){ printf 'R208 FAIL: %s\n' "$*" >&2; exit 1; }
run_exit(){
  got_expected=$2
  set +e
  "$1" >"$T/run.out" 2>"$T/run.err"
  got=$?
  set -e
  [ "$got" -eq "$got_expected" ] || fail "$1 returned $got, expected $got_expected; stderr=$(cat "$T/run.err")"
  [ ! -s "$T/run.out" ] || fail "$1 printed unexpected stdout"
  n=$((n+1))
}
for mode in opt dbg baseline combined; do
  opts=
  case "$mode" in
    dbg) opts=--debug;;
    baseline) opts=--baseline;;
    combined) opts='--debug --baseline';;
  esac
  for case_num in 0 1 2 3 4 5 6 7; do
    "$BIN" "$ROOT/tests/r208/ieee_$case_num.kru" "$T/ieee_${case_num}_$mode.elf" $opts || fail "IEEE fixture $case_num $mode"
    n=$((n+1))
    run_exit "$T/ieee_${case_num}_$mode.elf" 208
  done
  "$BIN" "$ROOT/tests/r208/clz.kru" "$T/clz_$mode.elf" $opts || fail "CLZ $mode"
  n=$((n+1))
  run_exit "$T/clz_$mode.elf" 208
  "$BIN" "$ROOT/tests/r208/totalorder_cse.kru" "$T/cse_$mode.elf" $opts || fail "totalorder CSE $mode"
  n=$((n+1))
  run_exit "$T/cse_$mode.elf" 208
  "$BIN" "$ROOT/tests/r208/fpenv.kru" "$T/fpenv_$mode.elf" $opts || fail "fenv $mode"
  n=$((n+1))
  run_exit "$T/fpenv_$mode.elf" 208
  "$BIN" "$ROOT/tests/r208/invalid_rounding.kru" "$T/invalidmode_$mode.elf" $opts || fail "invalid rounding fixture compilation $mode"
  n=$((n+1))
  run_exit "$T/invalidmode_$mode.elf" 101
  for raw in valid_clz32 valid_clz64 valid_fpgetround valid_isnormal valid_totalorder; do
    exp=0
    case "$raw" in
      valid_clz32) exp=32;;
      valid_clz64) exp=64;;
      valid_totalorder) exp=1;;
    esac
    "$BIN" "$ROOT/tests/r208/$raw.raw" "$T/$raw-$mode.elf" $opts || fail "valid raw $raw $mode"
    n=$((n+1))
    run_exit "$T/$raw-$mode.elf" "$exp"
  done
  for raw in invalid_clz_type invalid_fpgetround_arg invalid_fpgetround_imm invalid_fpsetround_type invalid_isnormal_type invalid_totalorder_type invalid_totalorder_undefined invalid_nextdown_imm; do
    if "$BIN" "$ROOT/tests/r208/$raw.raw" "$T/invalid-$mode.elf" $opts >"$T/out" 2>&1; then
      fail "accepted malformed typed Machine packet: $raw in $mode"
    fi
    [ ! -e "$T/invalid-$mode.elf" ] || fail 'bad typed Machine packet published output'
    n=$((n+1))
  done
  for expr in 'nextup64(1)' 'nextdown64(1)' 'totalorder64(1,1)' 'isnormal64(1)' 'issubnormal64(1)' 'iszero64(1)' 'fpgetround(1)' 'fpclearflags(1)' 'fpflags(1)' 'fpsetround(float64(1))'; do
    printf 'fn main()->i32 {let t:i32=%s; ret 0;}\n' "$expr" >"$T/bad.kru"
    if "$BIN" "$T/bad.kru" "$T/bad.elf" $opts >"$T/out" 2>&1; then
      fail "accepted bad source: $expr ($mode)"
    fi
    [ ! -e "$T/bad.elf" ] || fail 'bad source published output'
    n=$((n+1))
  done
  printf 'fn main()->i32 {let x:i32=1; let a:i32=clz32(x); ret a;}\n' >"$T/bad.kru"
  if "$BIN" "$T/bad.kru" "$T/bad.elf" $opts >"$T/out" 2>&1; then
     fail "accepted i32 input to clz32 ($mode)"
  fi
  n=$((n+1))
done
# FENV changes are runtime observable: no folding across MXCSR writes.
objdump -d -M intel "$T/cse_combined.elf" >"$T/cse.asm"
[ "$(grep -c 'setbe' "$T/cse.asm" || true)" -eq 1 ] || fail 'duplicate totalOrder64 calculations were not CSE-reused'
n=$((n+1))
objdump -d -M intel "$T/fpenv_combined.elf" >"$T/fpenv.asm"
grep -q 'stmxcsr' "$T/fpenv.asm" || fail 'missing hardware MXCSR save'
grep -q 'ldmxcsr' "$T/fpenv.asm" || fail 'missing hardware MXCSR restore'
grep -q 'addsd' "$T/fpenv.asm" || fail 'FP rounding test did not emit SSE2 addition'
grep -q 'divsd' "$T/fpenv.asm" || fail 'FP exception test did not emit division'
n=$((n+4))
objdump -d -M intel "$T/clz_combined.elf" >"$T/clz.asm"
grep -q '\bbsr\b' "$T/clz.asm" || fail 'CLZ baseline BSR fallback missing'
if grep -Eq '\b(lzcnt|tzcnt|popcnt|v[a-z]+)\b' "$T/clz.asm"; then fail 'CLZ emitted non-baseline instructions'; fi
n=$((n+2))
objdump -d -M intel "$T/ieee_0_combined.elf" >"$T/ieee.asm"
if grep -Eqi '\b(ucomisd|comisd|addsd|mulsd|divsd|v[a-z]+sd)\b' "$T/ieee.asm"; then
    fail 'exact IEEE bit stepping emitted FP compare/arithmetic'
fi
n=$((n+1))
if readelf -SW "$T/ieee_0_opt.elf" | grep -q '\.debug_frame'; then fail 'debug frame leaked into optimized ELF'; fi
n=$((n+1))
"$ROOT/kru" build "$ROOT/tests/r208/fpenv.kru" "$T/cli.elf" || fail 'CLI build not updated'
run_exit "$T/cli.elf" 208
"$ROOT/kru" check "$ROOT/tests/r208/fpenv.kru" >/dev/null || fail 'CLI typed check failed'
"$ROOT/kru" version | grep -Eq 'R2(0[89]|1[0-9]|2[0-9])' || fail 'CLI version predates IEEE fenv support'
"$ROOT/kru" help | grep -q 'fpclearflags' || fail 'CLI stale API help'
n=$((n+4))
printf 'R208 exact IEEE stepping/totalOrder, CLZ, MXCSR fenv, source/raw/CLI: %s checks passed\n' "$n"
