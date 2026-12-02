#!/bin/sh
# R207 exact IEEE bit-level source/typed-Machine protocol, native optimizer,
# and direct runtime EINTR retry verification, in four compiler modes.
# readelf/objdump/shell are TEST tools only, never production dependencies.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
BIN=${KRU_R207_BIN:-"$ROOT/kru-wide180"}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
n=0
fail(){ echo "R207 FAIL: $*" >&2; exit 1; }
run_expect(){
  file=$1; expected=$2; output=$3
  set +e
  "$file" >"$output" 2>"$T/errors"
  rc=$?
  set -e
  [ "$rc" -eq "$expected" ] || fail "$(basename "$file"): exit $rc expected $expected (stderr: $(cat "$T/errors"))"
  n=$((n+1))
}
for mode in optimized debug baseline combined; do
  case "$mode" in
    optimized) opts="";;
    debug) opts="--debug";;
    baseline) opts="--baseline";;
    combined) opts="--debug --baseline";;
  esac
  "$BIN" "$ROOT/tests/r207/ieee_bit_patterns.kru" "$T/ieee_$mode.elf" $opts || fail "IEEE source compile $mode"
  run_expect "$T/ieee_$mode.elf" 207 "$T/ieee_out"
  [ ! -s "$T/ieee_out" ] || fail 'IEEE test emitted unexpected stdout'
  n=$((n+1))
  "$BIN" "$ROOT/tests/r207/buffer_eintr.kru" "$T/io_$mode.elf" $opts || fail "buffer compile $mode"
  run_expect "$T/io_$mode.elf" 208 "$T/io_out"
  [ "$(cat "$T/io_out")" = 'AAAABB' ] || fail "partial I/O result incorrect in $mode"
  n=$((n+1))
  "$BIN" "$ROOT/tests/r207/valid_ieee.raw" "$T/raw_$mode.elf" $opts || fail "raw typed IEEE compile $mode"
  run_expect "$T/raw_$mode.elf" 1 "$T/raw_out"
  for bad in invalid_immediate invalid_operand invalid_pair invalid_reserved; do
    rm -f "$T/rejected.elf"
    if "$BIN" "$ROOT/tests/r207/$bad.raw" "$T/rejected.elf" $opts >"$T/bad_output" 2>&1; then
      fail "$bad accepted in $mode"
    fi
    [ ! -e "$T/rejected.elf" ] || fail "$bad published ELF in $mode"
    n=$((n+1))
  done
  # Every native built-in must be rejected when source types are wrong.
  for bad in 'isnan64(1)' 'isinf64(1)' 'isfinite64(1)' 'signbit64(1)' 'abs64(1)' 'copysign64(1,1)' 'copysign64(float64(1),1)'; do
    printf 'fn main()->i32 {let bad:i32=%s; ret 0;}\n' "$bad" >"$T/invalid.kru"
    rm -f "$T/invalid.elf"
    if "$BIN" "$T/invalid.kru" "$T/invalid.elf" $opts >/dev/null 2>&1; then
      fail "invalid source '$bad' accepted in $mode"
    fi
    [ ! -e "$T/invalid.elf" ] || fail 'invalid source published ELF'
    n=$((n+1))
  done
done
# Public CLI must also use the modified production backend on normal builds.
"$ROOT/kru" build "$ROOT/tests/r207/ieee_bit_patterns.kru" "$T/cli.elf" || fail 'public CLI native build failed'
run_expect "$T/cli.elf" 207 "$T/cli_out"
"$ROOT/kru" check "$ROOT/tests/r207/ieee_bit_patterns.kru" >/dev/null || fail 'public CLI typed check failed'
n=$((n+1))
"$ROOT/kru" version | grep -Eq 'R2(0[7-9]|1[0-9]|2[0-9])' || fail 'stale native CLI version'
n=$((n+1))
"$ROOT/kru" help | grep -q 'copysign64' || fail 'native CLI lacks IEEE feature help'
n=$((n+1))
# No FP arithmetic/comparisons in classification: signaling NaNs remain
# pure bitcarriers instead of changing MXCSR invalid-operation state.
objdump -d -M intel "$T/ieee_debug.elf" >"$T/ieee_dump"
if grep -Eqi '\b(ucomisd|comisd|addsd|mulsd|divsd|v[a-z]+sd)\b' "$T/ieee_dump"; then
  fail 'IEEE bit operations unexpectedly emit FP comparisons/arithmetic'
fi
n=$((n+1))
objdump -d -M intel "$T/io_debug.elf" >"$T/io_dump"
[ "$(grep -c 'cmp[[:space:]]\+eax,0xfffffffc' "$T/io_dump" || true)" -ge 2 ] || fail 'missing two runtime EINTR retry gates'
[ "$(grep -c '74 ef' "$T/io_dump" || true)" -ge 2 ] || fail 'runtime EINTR branch not encoded as fixed -17 byte loop'
n=$((n+2))
# Two additional real stdin paths, exercising both wide and legacy counts.
for kind in wide narrow; do
  if [ "$kind" = wide ]; then
    spec='let b:buffer=buf64(4); let k:i64=readbuf64(b,4); if k!=4 {ret 1;} if get64(b,0)!=90 {ret 2;}'
  else
    spec='let b:buffer=buf(4); let k:i32=readbuf(b,4); if k!=4 {ret 1;} if get(b,0)!=90 {ret 2;}'
  fi
  printf 'fn main()->i32 {%s ret 209;}\n' "$spec" >"$T/read_$kind.kru"
  "$BIN" "$T/read_$kind.kru" "$T/read_$kind.elf" --debug --baseline || fail "read $kind compile"
  set +e
  printf 'Zxyz' | "$T/read_$kind.elf" >"$T/read_out"
  code=$?
  set -e
  [ "$code" -eq 209 ] || fail "read $kind returned $code instead of 209"
  objdump -d -M intel "$T/read_$kind.elf" >"$T/read_$kind.asm"
  grep -q 'cmp[[:space:]]\+eax,0xfffffffc' "$T/read_$kind.asm" || fail "read $kind lacks EINTR retry"
  n=$((n+2))
done
# Non-debug output should not become dependent on DWARF unwind metadata.
if readelf -S "$T/ieee_optimized.elf" | grep -q '\.debug_frame'; then
  fail 'unexpected debug frame in optimized program'
fi
n=$((n+1))
printf 'R207 exact IEEE/optimizer/buffer-I/O/source-and-raw validation: %s checks passed\n' "$n"
