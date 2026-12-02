#!/bin/sh
# R200 differential/semantic regression: all compilation uses freestanding
# native x86-64 compilers, GNU as/ld used only when rebuilding the compiler.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
NEW=${KRU_R200_BIN:-"$ROOT/kru-wide180"}
REF=${KRU_R199_REF:-"$ROOT/tests/r200/r199-wide-reference"}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
N=0
run_pair() {
 name=$1 expected=$2
 rm -f "$T/new.elf" "$T/old.elf" "$T/new.out" "$T/old.out"
 "$NEW" "$T/$name.kru" "$T/new.elf" 2>"$T/err" || {
   echo "R200 compile failed ($name)" >&2; cat "$T/err" >&2; exit 1;
 }
 set +e
 "$T/new.elf" >"$T/new.out"; got=$?
 set -e
 [ "$got" -eq "$expected" ] || {
   echo "R200 wrong exit status $name: $got expected $expected" >&2; cat "$T/$name.kru" >&2; exit 1;
 }
 N=$((N+1))
 if [ -n "$REF" ]; then
   "$REF" "$T/$name.kru" "$T/old.elf" 2>"$T/ref.err" || {
     echo "R199 baseline failed ($name)" >&2; cat "$T/ref.err" >&2; exit 1;
   }
   set +e
   "$T/old.elf" >"$T/old.out"; old=$?
   set -e
   [ "$got" -eq "$old" ] && cmp -s "$T/new.out" "$T/old.out" || {
     echo "R200/R199 wrong-code mismatch ($name): $got vs $old" >&2; cat "$T/$name.kru" >&2; exit 1;
   }
   N=$((N+1))
 fi
}
# A full set of divisors, dynamic dividend values, and arithmetic widths.
# Source literal is typed by its enclosing expression.
for width in 32 64; do
 for divisor in 1 2 4 8 16 32 64 128 256 1024 32768; do
  for val in 0 1 3 127 255 1023 65535 999999; do
   expected=$((val / divisor + val % divisor))
   [ "$expected" -le 255 ] || expected=0
   cat >"$T/probe.kru" <<KRU
fn calc(x:u$width)->u$width {
  let d:u$width=$divisor;
  let q:u$width=x/d;
  let r:u$width=x%d;
  ret q+r;
}
fn main()->i32 {
  if calc($val)==$((val / divisor + val % divisor)) {ret 73;}
  ret 3;
}
KRU
   run_pair probe 73
  done
 done
done
# 64-bit denominators beyond 32-bit, including the unsigned high bit.
cat >"$T/high.kru" <<'KRU'
fn calc(x:u64)->u64 {
 let base:u64=65536;
 let k:u64=base*base;
 let high:u64=k*32768*65536;
 ret x/high+x%high;
}
fn main()->i32 {
 if calc(8589934590)==8589934590 {ret 94;}
 ret 0;
}
KRU
run_pair high 94
# A huge u64 dividend and 2^32 divisor exercise the high-half mask path.
cat >"$T/high_dividend.kru" <<'KRU'
fn split(x:u64)->u64 {
 let b:u64=65536;
 let d:u64=b*b;
 ret x/d+x%d;
}
fn main()->i32 {
 let b:u64=65536;
 let d:u64=b*b;
 let v:u64=d*32768*65536+12345;
 let e:u64=2147483647;
 if split(v)==e+1+12345 {ret 95;}
 ret 0;
}
KRU
run_pair high_dividend 95
# Runtime source reassignment invalidates a previously-known divisor.
cat >"$T/reassign.kru" <<'KRU'
fn calc(x:u32)->u32 {
 var d:u32=8;
 d+=3;
 let q:u32=x/d;
 let r:u32=x%d;
 ret q+r;
}
fn main()->i32 {if calc(100)==10 {ret 67;} ret 0;}
KRU
run_pair reassign 67
# Control-flow join: two different denominators cannot be conflated.
cat >"$T/join.kru" <<'KRU'
fn calc(x:u32)->u32 {
 var d:u32=8;
 if x>100 {d=7;} else {d=16;}
 let q:u32=x/d;
 let r:u32=x%d;
 ret q+r;
}
fn main()->i32 {if calc(128)==20 {if calc(39)==9 {ret 81;}} ret 0;}
KRU
run_pair join 81
# A backedge mutates the denominator; compile-time facts must NOT survive.
cat >"$T/loop.kru" <<'KRU'
fn calc(x:u32)->u32 {
 var d:u32=2; var sum:u32=0; var i:u32=0;
 while i<5 {sum+=x/d; d=d*2; i+=1;}
 ret sum;
}
fn main()->i32 {if calc(128)==124 {ret 89;} ret 0;}
KRU
run_pair loop 89
# Zero from a trusted constant retains the required status-101 trap.
for width in 32 64; do
 cat >"$T/divzero.kru" <<KRU
fn calc(x:u$width)->u$width {
 let d:u$width=0;
 ret x/d;
}
fn main()->i32 {if calc(123)==0 {ret 55;} ret 5;}
KRU
 run_pair divzero 101
 cat >"$T/remzero.kru" <<KRU
fn calc(x:u$width)->u$width {
 let d:u$width=0;
 ret x%d;
}
fn main()->i32 {if calc(123)==0 {ret 55;} ret 5;}
KRU
 run_pair remzero 101
done
# An effectful call is a barrier to prior constant facts.
cat >"$T/calls.kru" <<'KRU'
fn incr(x:u64)->u64 {ret x+1;}
fn calc(x:u64)->u64 {
 var d:u64=16;
 let y:u64=incr(x);
 d=d+1;
 ret y/d+y%d;
}
fn main()->i32 {if calc(255)==16 {ret 61;} ret 0;}
KRU
run_pair calls 61
# Generated mutation and branch cases: independent deterministic witnesses.
i=1
while [ "$i" -le 80 ]; do
  shift_count=$((i % 11))
  divisor=$((1 << shift_count))
  x=$(( (i * 991 + 17) % 150000 ))
  expected=$((x / divisor + x % divisor))
  cat >"$T/generated.kru" <<KRU
fn calc(x:u32)->u32 {
 let d:u32=$divisor;
 var y:u32=x;
 if y<$(($i * 10)) {y+=17;} else {y+=1;}
 ret y/d + y%d;
}
fn main()->i32 {
 if calc($x)==$(( (x + (x < i * 10 ? 17 : 1)) / divisor + (x + (x < i * 10 ? 17 : 1)) % divisor )) {ret 111;}
 ret 7;
}
KRU
  run_pair generated 111
  i=$((i+1))
done
printf 'R200 native unsigned strength/redefinition/CFG/trap: %s verified checks\n' "$N"
