#!/bin/sh
# R201 native-only whole-function constant/dominance differential verification.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
NEW=${KRU_R201_BIN:-"$ROOT/kru-wide180"}
REF=${KRU_R200_REF:-"$ROOT/tests/r201/r200-wide-reference"}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
N=0
run() {
 label=$1 status=$2
 rm -f "$T/new.elf" "$T/ref.elf"
 "$NEW" "$T/prog.kru" "$T/new.elf" 2>"$T/new.err" || { echo "R201 compile failed: $label" >&2; cat "$T/new.err" >&2; cat "$T/prog.kru" >&2; exit 1; }
 set +e
 "$T/new.elf" >"$T/new.stdout" 2>"$T/new.stderr"
 got=$?
 set -e
 [ "$got" -eq "$status" ] || { echo "R201 wrong exit: $label ($got != $status)" >&2; cat "$T/prog.kru" >&2; exit 1; }
 N=$((N+1))
 "$REF" "$T/prog.kru" "$T/ref.elf" 2>"$T/ref.err" || { echo "R200 reference compile failed: $label" >&2; cat "$T/ref.err" >&2; cat "$T/prog.kru" >&2; exit 1; }
 set +e
 "$T/ref.elf" >"$T/ref.stdout" 2>"$T/ref.stderr"
 refcode=$?
 set -e
 [ "$refcode" -eq "$got" ] && cmp -s "$T/new.stdout" "$T/ref.stdout" && cmp -s "$T/new.stderr" "$T/ref.stderr" || { echo "R201/R200 mismatch: $label ($got/$refcode)" >&2; cat "$T/prog.kru" >&2; exit 1; }
 N=$((N+1))
}
# Immutable value computed before unpredictable branch and reused after join;
# immutable arithmetic and conversions across backward edges.
for x in 0 1 2 3 5 17 31 64 127 128 255 256 1023; do
 for k in 0 1 7 13 31 63 99; do
   result=$(( ((k * 17 + 3) ^ (k + 31)) & 255 ))
   expected=$(( (result + x) % 2 ))
   cat > "$T/prog.kru" <<KRU
fn work(x:i32)->i32 {
  let a:i32=$k*17+3;
  let b:i32=$k+31;
  let c:i32=(a^b)&255;
  var y:i32=x;
  if y>17 {y-=3;} else {y+=7;}
  if c==$result {if y>10000 {ret 6;} }
  let d:i32=c+1;
  var i:i32=0;
  while i<4 {y+=d; i+=1;}
  if d==$((result+1)) {ret 91;}
  ret 2;
}
fn main()->i32 {ret work($x);}
KRU
   run "immutable-join-$x-$k" 91
 done
done
# Single-def value feeding a nested branch; both branches have effects.
cat > "$T/prog.kru" <<'KRU'
fn calc(x:i32)->i32 {
 let d:i32=12*8;
 let e:i32=d+4;
 if x>9 {putc(65);} else {putc(66);}
 if e==100 {putc(67);} else {putc(68);}
 ret 65;
}
fn main()->i32 {ret calc(3);}
KRU
run effectful_calls_and_joins 65
# Parameter and multiple writes MUST remain unknown; nested joins.
cat > "$T/prog.kru" <<'KRU'
fn f(x:i32)->i32 {
 var m:i32=16;
 if x>2 {m=7;} else {m=11;}
 let c:i32=m*4;
 if c==28 {ret 77;}
 if c==44 {ret 81;}
 ret 1;
}
fn main()->i32 {ret f(0);}
KRU
run mutable_phi_like 81
# Non-SSA source local modified by for loop; constant derived before loop.
cat > "$T/prog.kru" <<'KRU'
fn f(x:i32)->i32 {
 let a:i32=4*8;
 var m:i32=0;
 while m<4 {m+=1;}
 if a==32 {ret m+89;}
 ret 1;
}
fn main()->i32 {ret f(0);}
KRU
run backedge_constant 93
# Checked integer division by zero: zero cannot become an untrapped constant.
cat > "$T/prog.kru" <<'KRU'
fn main()->i32 {
 let a:i32=19;
 let b:i32=4-4;
 if a>10 {let c:i32=a/ b; ret c;}
 ret 0;
}
KRU
run trapped_division 101
# Calls and memory effects cannot be erased even with constant operands.
cat > "$T/prog.kru" <<'KRU'
fn main()->i32 {
 let a:buffer=buf(8);
 let k:i32=2*9;
 a[0]=65;
 let b:buffer=subbuf(a,0,1);
 putc(b[0]);
 if k==18 {ret 94;}
 ret 1;
}
KRU
run buffer_alias 94
# Float operations can set MXCSR flags: must never turn into integer constants.
cat > "$T/prog.kru" <<'KRU'
fn main()->i32 {
 let z:f64=float64(0);
 let x:f64=float64(7);
 let w:f64=x+z;
 if w==x {ret 98;}
 ret 0;
}
KRU
run floating_effect 98
printf 'R201 global immutable/CFG/effects differential: %s checks passed\n' "$N"
