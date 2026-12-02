#!/bin/sh
# Native f64/i64 conversion conformance; all programs compiled by native assembler compiler.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
BIN=${KRU_R201_BIN:-"$ROOT/kru-wide180"}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
N=0
check() {
  expected=$1
  rm -f "$T/a.elf"
  "$BIN" "$T/a.kru" "$T/a.elf" 2>"$T/log" || { echo "compile failure" >&2; cat "$T/a.kru" "$T/log" >&2; exit 1; }
  set +e
  "$T/a.elf" >"$T/out" 2>"$T/err"
  got=$?
  set -e
  [ "$got" -eq "$expected" ] || { echo "wrong status $got != $expected" >&2; cat "$T/a.kru" >&2; exit 1; }
  N=$((N+1))
}
for val in 0 1 2 3 10 100 255 65535 1048576 2147483647 2147483648 4294967295 9007199254740992; do
 cat >"$T/a.kru" <<KRU
fn roundtrip(x:i64)->i64 {let f:f64=float64i64(x); ret trunci64(f);}
fn main()->i32 {if roundtrip($val)==$val {ret 81;} ret 0;}
KRU
 check 81
 cat >"$T/a.kru" <<KRU
fn roundtrip(x:i64)->i64 {let f:f64=float64i64(x); ret trunci64(f);}
fn main()->i32 {if roundtrip(-$val)==-$val {ret 82;} ret 0;}
KRU
 check 82
done
# Small non-integral exact source doubles must truncate toward zero.
for entry in '4611235658464650854 1' '13834607695319426662 -1'; do
 set -- $entry
 cat >"$T/a.kru" <<KRU
fn main()->i32 {let b:u64=$1; let x:f64=f64bits(b); if trunci64(x)==$2 {ret 91;} ret 0;}
KRU
 check 91
done
# -2^63 is valid despite sharing the invalid-conversion sentinel bit pattern.
cat >"$T/a.kru" <<'KRU'
fn main()->i32 {
 let b:u64=14114281232179134464;
 let x:f64=f64bits(b);
 let min:i64=-9223372036854775808;
 if trunci64(x)==min {ret 92;}
 ret 0;
}
KRU
check 92
# These are invalid: positive/negative infinity, NaN, +2^63, < -2^63.
for bits in 9218868437227405312 18442240474082181120 9221120237041090560 4890909195324358656 14114281232179134466 9094988921128908188; do
 cat >"$T/a.kru" <<KRU
fn main()->i32 {let b:u64=$bits; let x:f64=f64bits(b); let y:i64=trunci64(x); if y==1 {ret 7;} ret 10;}
KRU
 check 101
done
# Negative compile-time wire typing for both new ops is done by the
# inherited raw typed gate as part of the release script.
printf 'R201 f64/i64 SSE2 conversion: %s native checks passed\n' "$N"
