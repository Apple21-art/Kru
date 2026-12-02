#!/bin/sh
# Native R203 ISA specialization and debug type conformance.
# Development harness uses shell/binutils/Perl; the compiler and generated
# executable are entirely freestanding native x86-64 assembly/machine code.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
WIDE=${KRU_R203_BIN:-"$ROOT/kru-wide180"}
REF=${KRU_R202_REF:-"$ROOT/tests/r203/r202-wide-reference"}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
N=0
expect_status() {
  file=$1; expected=$2
  set +e
  "$file" >"$T/out" 2>"$T/err"
  code=$?
  set -e
  [ "$code" -eq "$expected" ] || { echo "R203 unexpected status $code != $expected: $file" >&2; cat "$T/err" >&2; exit 1; }
  N=$((N+1))
}
# Mix legacy and new lowering inside repeated loops and real interprocedural calls.
for mode in auto baseline debug both reversed; do
  rm -f "$T/$mode.elf"
  case "$mode" in
    auto) "$WIDE" "$ROOT/tests/r203/dispatch_stress.kru" "$T/$mode.elf" ;;
    baseline) "$WIDE" "$ROOT/tests/r203/dispatch_stress.kru" "$T/$mode.elf" --baseline ;;
    debug) "$WIDE" "$ROOT/tests/r203/dispatch_stress.kru" "$T/$mode.elf" --debug ;;
    both) "$WIDE" "$ROOT/tests/r203/dispatch_stress.kru" "$T/$mode.elf" --debug --baseline ;;
    reversed) "$WIDE" "$ROOT/tests/r203/dispatch_stress.kru" "$T/$mode.elf" --baseline --debug ;;
  esac
  N=$((N+1))
  expect_status "$T/$mode.elf" 96
done
# Feature instructions only appear when the emitted code is CPUID-gated.
perl -0777 -e 'local $/; open my $f,"<",$ARGV[0] or die $!; my $b=<$f>;
 die "missing POPCNT" if index($b,pack("H*","f3480fb8c0"))<0;
 die "missing TZCNT" if index($b,pack("H*","f3480fbcc0"))<0;
 die "missing CPUID" if index($b,pack("H*","0fa2"))<0;
' "$T/auto.elf"
N=$((N+3))
for file in "$T/baseline.elf" "$T/both.elf" "$T/reversed.elf"; do
  perl -0777 -e 'local $/; open my $f,"<",$ARGV[0] or die $!; my $b=<$f>;
   for my $s ("f3480fb8c0","f3480fbcc0","f30fbcc0","0fa2") {
     die "unexpected optional feature $s" if index($b,pack("H*",$s))>=0;
   }' "$file"
  N=$((N+1))
done
# True DWARF type graph and formal records; each record decodes with readelf.
readelf --debug-dump=info "$T/debug.elf" > "$T/dwarfdump"
for name in i32 i64 u64 u32 u8 u16 i8 i16 buffer_handle f64; do
 grep -q "DW_AT_name.*: $name$" "$T/dwarfdump" || { echo "missing DWARF type $name" >&2; exit 1; }
 N=$((N+1))
done
grep -q DW_TAG_formal_parameter "$T/dwarfdump"; N=$((N+1))
grep -q DW_AT_type "$T/dwarfdump"; N=$((N+1))
readelf --debug-dump=info "$T/debug.elf" 2>"$T/dwarferr" | grep -q 'DW_TAG_subprogram'; N=$((N+1))
[ ! -s "$T/dwarferr" ] || { cat "$T/dwarferr"; exit 1; }
# Malformed source tags reject cleanly, without output publication.
for expr in 'popcnt32(x)' 'ctz32(x)'; do
 cat > "$T/bad.kru" <<KRU
fn main()->i32 {let x:u64=1; ret $expr;}
KRU
 rm -f "$T/bad.elf"
 if "$WIDE" "$T/bad.kru" "$T/bad.elf" >/dev/null 2>&1 || [ -e "$T/bad.elf" ]; then echo 'accepted invalid u64/u32 cast' >&2; exit 1; fi
 N=$((N+1))
done
for expr in 'popcnt64(x)' 'ctz64(x)'; do
 cat > "$T/bad.kru" <<KRU
fn main()->i32 {let x:u32=1; ret $expr;}
KRU
 rm -f "$T/bad.elf"
 if "$WIDE" "$T/bad.kru" "$T/bad.elf" >/dev/null 2>&1 || [ -e "$T/bad.elf" ]; then echo 'accepted invalid u32/u64 cast' >&2; exit 1; fi
 N=$((N+1))
done
# CLI option parser must reject junk and repeated flags before publishing.
for flag in --nonsense --base --baseline-; do
 rm -f "$T/bad.elf"
 if "$WIDE" "$ROOT/tests/r203/dispatch_stress.kru" "$T/bad.elf" "$flag" >/dev/null 2>&1 || [ -e "$T/bad.elf" ]; then echo "accepted bad flag $flag" >&2; exit 1; fi
 N=$((N+1))
done
for flag in '--debug --debug' '--baseline --baseline'; do
 set -- $flag
 rm -f "$T/bad.elf"
 if "$WIDE" "$ROOT/tests/r203/dispatch_stress.kru" "$T/bad.elf" "$1" "$2" >/dev/null 2>&1 || [ -e "$T/bad.elf" ]; then echo 'accepted duplicate flag' >&2; exit 1; fi
 N=$((N+1))
done
# Independent raw packet validator; no source parser involved.
for n in 0 1 2 3 4 5 6 7; do
 as --64 --defsym BADCASE="$n" -o "$T/p.o" "$ROOT/tests/r203/raw_count_packet.S"
 objcopy --dump-section .rodata="$T/raw.wmach" "$T/p.o"
 rm -f "$T/raw.elf"
 if [ "$n" = 0 ]; then
  "$WIDE" "$T/raw.wmach" "$T/raw.elf" --baseline
  expect_status "$T/raw.elf" 3
 else
  if "$WIDE" "$T/raw.wmach" "$T/raw.elf" >/dev/null 2>&1 || [ -e "$T/raw.elf" ]; then echo "accepted malformed Machine packet $n" >&2; exit 1; fi
  N=$((N+1))
 fi
done
# Source programs which do not use R203 opcodes remain binary-identical to R202.
for fixture in "$ROOT/tests/r189/float.kru" "$ROOT/tests/r201/fixture_global_constants.kru"; do
 rm -f "$T/ref.elf" "$T/new.elf"
 "$REF" "$fixture" "$T/ref.elf"
 "$WIDE" "$fixture" "$T/new.elf"
 # R205 intentionally changes the floating-point function call ABI from
 # opaque integer carriers to System V XMM0..XMM7, so byte-for-byte equality
 # is obsolete for float.kru. Keep the semantic expectation (77) and retain
 # exact byte equality for the unchanged integer-only fixture.
 if [ "${KRU_ABI_SYSV:-0}" = 1 ] && [ "$fixture" = "$ROOT/tests/r189/float.kru" ]; then
  set +e; "$T/new.elf"; abi_status=$?; set -e
  [ "$abi_status" -eq 77 ] || { echo "R205 floating ABI regression" >&2; exit 1; }
 elif [ "${KRU_TAILCALL_ABI:-0}" = 1 ]; then
  # R209 deliberately replaces certain call+return sequences with tail
  # jumps. Exact binary identity is no longer meaningful, but executable
  # status and stdout must still agree with the archived R202 compiler.
  set +e
  "$T/ref.elf" >"$T/ref.out"; ref_status=$?
  "$T/new.elf" >"$T/new.out"; new_status=$?
  set -e
  [ "$ref_status" -eq "$new_status" ] || { echo "R209 tailcall semantic exit divergence: $fixture" >&2; exit 1; }
  cmp "$T/ref.out" "$T/new.out" || { echo "R209 tailcall stdout divergence: $fixture" >&2; exit 1; }
 else
  cmp "$T/ref.elf" "$T/new.elf" || { echo "R202 non-feature binary compatibility regression: $fixture" >&2; exit 1; }
 fi
 N=$((N+1))
done
# The public native CLI must forward both options and its digest pin.
"$ROOT/kru" wide-build "$ROOT/tests/r203/dispatch_stress.kru" "$T/cli.elf" --debug --baseline
expect_status "$T/cli.elf" 96
printf 'R203 CPU dispatch/DWARF/source/raw-Machine: %s checks passed\n' "$N"
