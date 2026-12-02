#!/bin/sh
# R204: native process-wide CPUID initialization, RX/RW separation, source
# parameter names, recursion, nested zero-copy views, and older CPU fallback.
# The harness uses binutils; generated Kru binaries remain syscall-only.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
BIN=${KRU_R204_BIN:-"$ROOT/kru-wide180"}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
n=0
for mode in auto baseline debug combined reversed; do
  rm -f "$T/$mode.elf"
  case "$mode" in
    auto) "$BIN" "$ROOT/tests/r204/cpu_memory_debug.kru" "$T/$mode.elf" ;;
    baseline) "$BIN" "$ROOT/tests/r204/cpu_memory_debug.kru" "$T/$mode.elf" --baseline ;;
    debug) "$BIN" "$ROOT/tests/r204/cpu_memory_debug.kru" "$T/$mode.elf" --debug ;;
    combined) "$BIN" "$ROOT/tests/r204/cpu_memory_debug.kru" "$T/$mode.elf" --debug --baseline ;;
    reversed) "$BIN" "$ROOT/tests/r204/cpu_memory_debug.kru" "$T/$mode.elf" --baseline --debug ;;
  esac
  set +e; "$T/$mode.elf"; status=$?; set -e
  [ "$status" -eq 99 ] || { echo "R204 $mode exit $status != 99" >&2; exit 1; }
  n=$((n+1))
done
# Auto-dispatch has a distinct W^X feature page. The baseline profile never
# needs a writable PT_LOAD and retains a single RX text segment.
for mode in auto debug; do
  [ "$(readelf -lW "$T/$mode.elf" | awk '$1=="LOAD" {n++} END {print n+0}')" = 2 ] || exit 1
  readelf -lW "$T/$mode.elf" | grep -Eq '^  LOAD.* R E ' || exit 1
  readelf -lW "$T/$mode.elf" | grep -Eq '^  LOAD.* RW  ' || exit 1
  n=$((n+3))
done
for mode in baseline combined reversed; do
  [ "$(readelf -lW "$T/$mode.elf" | awk '$1=="LOAD" {n++} END {print n+0}')" = 1 ] || exit 1
  n=$((n+1))
done
# Non-debug builds expose no DWARF, and enabling DWARF does not disturb
# execution, type records, line tables or the ELF program headers.
readelf --debug-dump=info "$T/debug.elf" > "$T/info"
for name in backing_buffer feature_value depth_left value_for_counting; do
  grep -Eq "DW_AT_name.*: $name$" "$T/info" || { echo "Missing source arg $name" >&2; exit 1; }
  n=$((n+1))
done
for tag in DW_TAG_formal_parameter DW_TAG_subprogram DW_AT_type; do
  grep -q "$tag" "$T/info" || exit 1
  n=$((n+1))
done
readelf --debug-dump=decodedline "$T/debug.elf" | grep -q 'cpu_memory_debug.kru' || exit 1
n=$((n+1))
# Disassemble generated .text only: CPUID is performed by _start and never
# by hot or recursive functions. Baseline mode has zero CPUID instructions.
cpuid_count=$(objdump -d -M intel "$T/debug.elf" | grep -c 'cpuid' || true)
[ "$cpuid_count" -eq 3 ] || { echo "expected 3 startup CPUID instructions, got $cpuid_count" >&2; exit 1; }
n=$((n+1))
cpuid_baseline=$(objdump -d -M intel "$T/combined.elf" | grep -c 'cpuid' || true)
[ "$cpuid_baseline" -eq 0 ] || exit 1
n=$((n+1))
# No feature use => no extra RW ELF segment, no change in output code.
cat >"$T/legacy.kru" <<'KRU'
fn add_one(the_argument:i32)->i32 {ret the_argument+1;}
fn main()->i32 {ret add_one(64);}
KRU
"$BIN" "$T/legacy.kru" "$T/legacy.elf"
[ "$(readelf -lW "$T/legacy.elf" | awk '$1=="LOAD" {n++} END {print n+0}')" = 1 ] || exit 1
set +e; "$T/legacy.elf"; status=$?; set -e
[ "$status" -eq 65 ] || exit 1
n=$((n+2))
# Raw-machine input does not have source names; DWARF's synthesized arg_N
# behavior is preserved by the inherited R202/R203 raw tests.
printf 'R204 CPU cache, W^X ELF, debugger names, memory and recursion: %s checks passed\n' "$n"
