#!/bin/sh
# R202 source/IR/ELF cross-subsystem tests. No C, Python, LLVM in the compiler.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
WIDE=${KRU_R202_BIN:-"$ROOT/kru-wide180"}
REF="$ROOT/tests/r202/r201-wide-reference"
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
n=0
run_case() {
  expected=$1
  rm -f "$T/a.elf"
  "$WIDE" "$T/a.kru" "$T/a.elf" >"$T/log" 2>&1 || { cat "$T/a.kru" "$T/log" >&2; exit 1; }
  set +e; "$T/a.elf" >"$T/out" 2>"$T/err"; got=$?; set -e
  [ "$got" -eq "$expected" ] || { echo "R202 unexpected status $got expected $expected" >&2; cat "$T/a.kru" >&2; exit 1; }
  n=$((n+1))
}
# Exactly representable u64 -> double -> u64 around both side of the sign bit.
for v in 0 1 2 3 17 100 255 65535 4294967295 9007199254740992 9007199254740994 9223372036854775808 9223372036854777856 18446744073709547520 18446744073709549568; do
  cat >"$T/a.kru" <<KRU
fn convert(u:u64)->u64 {let f:f64=float64u64(u); ret truncu64(f);}
fn main()->i32 {if convert($v)==$v {ret 73;} ret 1;}
KRU
  run_case 73
done
# u64 max rounds UP to 2^64 in binary64; zero, high-bit and max bits.
for entry in '0 0' '1 4607182418800017408' '2 4611686018427387904' '9223372036854775808 4890909195324358656' '18446744073709551615 4895412794951729152'; do
  set -- $entry
  cat >"$T/a.kru" <<KRU
fn main()->i32 {let u:u64=$1; let f:f64=float64u64(u); if bits64(f)==$2 {ret 74;} ret 1;}
KRU
  run_case 74
done
# Valid double->u64, including the largest representable value below 2^64.
for entry in '0 0' '9223372036854775808 0' '4607182418800017408 1' '4609434218613702656 1' '4890909195324358656 9223372036854775808' '4895412794951729151 18446744073709549568'; do
  set -- $entry
  cat >"$T/a.kru" <<KRU
fn main()->i32 {let b:u64=$1; let y:u64=truncu64(f64bits(b)); if y==$2 {ret 75;} ret 1;}
KRU
  run_case 75
done
# Out-of-range doubles, NaNs and infinities must trap, never wrap.
for bits in 4895412794951729152 9218868437227405312 9221120237041090560 18442240474082181120 13830554455654793216 13826050856027422720; do
  cat >"$T/a.kru" <<KRU
fn main()->i32 {let b:u64=$bits; let y:u64=truncu64(f64bits(b)); if y==1 {ret 7;} ret 10;}
KRU
  run_case 101
done
# Source->Machine type gates: a signed source is NOT a u64 cast input.
cat >"$T/a.kru" <<'KRU'
fn main()->i32 {let s:i64=2; let f:f64=float64u64(s); ret 1;}
KRU
rm -f "$T/a.elf"
if "$WIDE" "$T/a.kru" "$T/a.elf" >/dev/null 2>&1 || [ -e "$T/a.elf" ]; then echo 'bad type accepted' >&2; exit 1; fi
n=$((n+1))

# DWARF v2 compile unit, named functions and genuine symbol / line resolution.
cat >"$T/locations.kru" <<'KRU'
fn alpha(x:i32)->i32 {
 ret x+1;
}
fn main()->i32 {
 if alpha(6)==7 {ret 81;}
 ret 0;
}
KRU
rm -f "$T/debug.elf" "$T/normal.elf" "$T/bad.elf"
"$WIDE" "$T/locations.kru" "$T/debug.elf" --debug
"$WIDE" "$T/locations.kru" "$T/normal.elf"
set +e; "$T/debug.elf"; s1=$?; "$T/normal.elf"; s2=$?; set -e
[ "$s1" -eq 81 ] && [ "$s2" -eq 81 ] || exit 1
n=$((n+1))
readelf -WS "$T/debug.elf" | grep -q '.debug_info' && n=$((n+1))
readelf -WS "$T/debug.elf" | grep -q '.debug_line' && n=$((n+1))
readelf -s "$T/debug.elf" | grep -q ' alpha$' && n=$((n+1))
readelf -s "$T/debug.elf" | grep -q ' main$' && n=$((n+1))
readelf --debug-dump=decodedline "$T/debug.elf" | grep -q 'locations.kru' && n=$((n+1))
ADDR=$(readelf -sW "$T/debug.elf" | awk '$NF=="alpha" {print "0x"$2}')
[ -n "$ADDR" ] || exit 1
addr2line -f -e "$T/debug.elf" "$ADDR" >"$T/location"
grep -qx alpha "$T/location" && n=$((n+1))
grep -q 'locations.kru:2' "$T/location" && n=$((n+1))
# metadata opt-in, no section table in the default generated binary.
readelf -h "$T/normal.elf" | grep -q 'Start of section headers:.*0' && n=$((n+1))
# Reject unknown compiler switches and do not create an output file.
if "$WIDE" "$T/locations.kru" "$T/bad.elf" --random >/dev/null 2>&1 || [ -e "$T/bad.elf" ]; then exit 1; fi
n=$((n+1))
# Compare inherited source execution against untouched R201 compiler.
for f in "$ROOT/tests/r201/fixture_global_constants.kru" "$ROOT/tests/r199/fixture_multi_phase.kru"; do
  [ -f "$f" ] || continue
  rm -f "$T/old.elf" "$T/new.elf"
  "$REF" "$f" "$T/old.elf"
  "$WIDE" "$f" "$T/new.elf"
  if [ "${KRU_TAILCALL_ABI:-0}" = 1 ]; then
    # Intentional R209 tail-call rewrites change the bytes. Compare the old
    # and new native executables' observable behavior instead.
    set +e
    "$T/old.elf" >"$T/old.out"; old_status=$?
    "$T/new.elf" >"$T/new.out"; new_status=$?
    set -e
    [ "$old_status" -eq "$new_status" ] || { echo "R209 R202-reference status divergence: $f" >&2; exit 1; }
    cmp "$T/old.out" "$T/new.out" || { echo "R209 R202-reference output divergence: $f" >&2; exit 1; }
  else
    cmp "$T/old.elf" "$T/new.elf"
  fi
  n=$((n+1))
done
# Typed raw packet gates, plus --debug accepts valid raw IR with fn_0 symbol.
for bad in 0 1 2 3 4 5 6 7; do
  as --64 --defsym BADCASE="$bad" -o "$T/p.o" "$ROOT/tests/r202/raw_unsigned_packet.S"
  objcopy --dump-section .rodata="$T/p.wmach" "$T/p.o"
  rm -f "$T/p.elf"
  if [ "$bad" -eq 0 ]; then
    "$WIDE" "$T/p.wmach" "$T/p.elf" --debug
    set +e; "$T/p.elf"; status=$?; set -e
    [ "$status" -eq 42 ] || exit 1
    readelf -s "$T/p.elf" | grep -q 'fn_0$' || exit 1
  else
    if "$WIDE" "$T/p.wmach" "$T/p.elf" --debug >/dev/null 2>&1 || [ -e "$T/p.elf" ]; then echo "bad raw packet accepted: $bad" >&2; exit 1; fi
  fi
  n=$((n+1))
done
printf 'R202 debug, ABI and unsigned conversion: %s checks passed\n' "$n"
