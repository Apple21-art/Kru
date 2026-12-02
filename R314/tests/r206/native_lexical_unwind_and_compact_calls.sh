#!/bin/sh
# R206 native-only execution and readelf/objdump inspection gates.
# readelf/objdump are harness-only analyzers, never part of Kru compilation.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
BIN=${KRU_R206_BIN:-"$ROOT/kru-wide180"}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
n=0
fail(){ echo "R206 FAIL: $*" >&2; exit 1; }
run_expect(){
  file=$1; want=$2
  set +e
  "$file"
  got=$?
  set -e
  [ "$got" -eq "$want" ] || fail "$(basename "$file") exited $got, wanted $want"
  n=$((n+1))
}
for mode in normal debug baseline combined; do
  case "$mode" in
    normal) options="" ;;
    debug) options="--debug" ;;
    baseline) options="--baseline" ;;
    combined) options="--debug --baseline" ;;
  esac
  "$BIN" "$ROOT/tests/r206/lexical_and_abi.kru" "$T/lexical_$mode.elf" $options || fail "lexical compile $mode"
  run_expect "$T/lexical_$mode.elf" 15
  "$BIN" "$ROOT/tests/r206/large_call.kru" "$T/call_$mode.elf" $options || fail "call compile $mode"
  run_expect "$T/call_$mode.elf" 93
done
# The baseline program remains a tight statically linked ELF with no loadable
# debug information; no runtime machinery is added for local DIEs/frames.
if readelf -S "$T/lexical_normal.elf" | grep -q '\.debug_frame'; then
  fail 'debug frame leaked into normal image'
fi
n=$((n+1))
readelf --debug-dump=info "$T/lexical_debug.elf" >"$T/info" 2>"$T/errors" || fail "invalid DWARF info"
readelf --debug-dump=frames "$T/lexical_debug.elf" >"$T/frames" 2>>"$T/errors" || fail 'invalid CIE/FDE'
[ ! -s "$T/errors" ] || fail "debug reader warnings: $(cat "$T/errors")"
n=$((n+1))
[ "$(grep -c DW_TAG_variable "$T/info" || true)" -ge 5 ] || fail 'missing source local DIEs'
n=$((n+1))
# Main's final source local must not leak across into mix's prologue.
# Compare actual DWARF addresses instead of hard-coding an ELF offset.
awk '
  /DW_TAG_subprogram/ { in_main=0; seen_main=0 }
  /DW_AT_name[[:space:]]+: main$/ { seen_main=1 }
  seen_main && /DW_AT_high_pc/ { main_hi=$NF; seen_main=0; in_main=1; next }
  in_main && /DW_TAG_lexical_block/ { in_block=1; next }
  in_block && /DW_AT_high_pc/ {
    if ($NF != main_hi) exit 1
    ok=1; exit
  }
  END { if (!ok) exit 1 }
' "$T/info" || fail 'main lexical range crossed function boundary'
n=$((n+1))
# The new debugger frame records must never become allocated runtime data.
readelf -SW "$T/lexical_debug.elf" | awk '
  /[.]debug_frame/ { if ($0 ~ /[[:space:]]A[[:space:]]/) exit 1; found=1 }
  END { if (!found) exit 1 }
' || fail 'debug frame unexpectedly loadable'
n=$((n+1))
for name in beginning inner one; do
  grep -Eq "DW_AT_name[[:space:]]+: $name$" "$T/info" || fail "missing local $name"
  n=$((n+1))
done
[ "$(grep -Ec 'DW_AT_name[[:space:]]+: state$' "$T/info" || true)" -eq 2 ] || fail 'nested shadow variables not separated'
n=$((n+1))
[ "$(grep -c DW_TAG_lexical_block "$T/info" || true)" -ge 5 ] || fail 'missing scoped ranges'
n=$((n+1))
[ "$(grep -c ' FDE ' "$T/frames" || true)" -eq 2 ] || fail 'missing or excess function unwind records'
n=$((n+1))
[ "$(grep -c DW_CFA_restore_state "$T/frames" || true)" -ge 4 ] || fail 'multiple early returns not modeled'
n=$((n+1))
# On LEAVE, CFI must switch back from rbp+16 to rsp+8 (before RET).
grep -Eq 'DW_CFA_def_cfa: r7 \(rsp\) ofs 8' "$T/frames" || fail 'no return CFA switch'
n=$((n+1))
# The outgoing call frame fits an imm8: 16 i32 params imply 10 spills.
objdump -d -M intel "$T/call_debug.elf" >"$T/disasm" || fail 'disassembly failed'
grep -Eq 'sub[[:space:]]+rsp,0x50' "$T/disasm" || fail 'not using compact stack reserve'
grep -Eq 'add[[:space:]]+rsp,0x50' "$T/disasm" || fail 'not using compact stack restore'
grep -Eq 'mov[[:space:]]+QWORD PTR \[rsp\+0x48\],rax' "$T/disasm" || fail 'missing last compact spill slot'
n=$((n+3))
# Minimum-code-size no-debug release must not import debug frames from debug output.
normal=$(wc -c <"$T/call_normal.elf")
[ "$normal" -le 1450 ] || fail "call image unexpectedly large: $normal"
n=$((n+1))
# Invalid inputs must not publish an executable, including in debug mode.
printf 'fn main()->i32 {let missing:i32=unknown;ret missing;}\n' >"$T/invalid.kru"
if "$BIN" "$T/invalid.kru" "$T/invalid.elf" --debug >/dev/null 2>&1; then
  fail 'invalid source compiled'
fi
[ ! -e "$T/invalid.elf" ] || fail 'bad program published executable'
n=$((n+1))
printf 'R206 scoped DWARF, complete prologue/return CFI, and compact mixed-call ABI: %s checks passed\n' "$n"
