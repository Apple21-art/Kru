#!/bin/sh
# R211: worklist CFG reachability and function-width-sized must-defined rows.
# Compilers are freestanding native ELFs. awk/shell are TEST-ONLY generators.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
BIN=${KRU_R211_BIN:-"$ROOT/kru-wide180"}
REF=${KRU_R210_REF:-}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
n=0
fail() { printf 'R211 FAIL: %s\n' "$*" >&2; exit 1; }
awk 'BEGIN {print "fn main()->i32 {var x:i32=0;";for(i=0;i<5300;i++) print "x=x+1;"; print "ret x;}"}' > "$T/linear.kru"
cat > "$T/loops.kru" <<'KRU'
fn f(n:i32)->i32 {
  var s:i32=0; var i:i32=0;
  while i<n {
    let base:i32=i+5;
    if (i&1)==0 {s+=base;} else {s+=i;}
    if i<3 {s+=2;} else {s+=4;}
    i+=1;
  }
  ret s;
}
fn main()->i32 {ret f(12);}
KRU
cat > "$T/backedges.kru" <<'KRU'
fn inner(k:i32)->i32 {
 var i:i32=0; var r:i32=1;
 while i<k { var j:i32=0; while j<4 { if j==2 {r=r+3;} else {r=r+1;} j+=1; } i+=1; }
 ret r;
}
fn main()->i32 {ret inner(11);}
KRU
cat > "$T/reuse.kru" <<'KRU'
fn a(x:i32)->i32 {ret x+1;}
fn b(x:i32)->i32 {var y:i32=x; while y<200 {y+=3;} ret y;}
fn c(x:i32)->i32 {let y:i32=a(x); if y<10 {ret b(y);} ret y;}
fn main()->i32 {ret c(6);}
KRU
# Diamond-shaped CFGs, many joins and cyclic predecessors.
awk 'BEGIN {print "fn choose(n:i32)->i32 {var x:i32=n;";
for(i=0;i<800;i++) print "if (x&1)==0 { x=x+3; } else { x=x+1; }";
print "ret x;}"; print "fn main()->i32 {ret choose(7);}"}' > "$T/diamonds.kru"
for mode in opt debug baseline combined; do
  flags=''
  case "$mode" in debug) flags='--debug';;baseline) flags='--baseline';;combined) flags='--debug --baseline';; esac
  for name in linear loops backedges reuse diamonds; do
    "$BIN" "$T/$name.kru" "$T/$name-$mode.elf" $flags || fail "compile $name/$mode"
    n=$((n+1))
    set +e
    "$T/$name-$mode.elf" >"$T/$name-$mode.out"
    code=$?
    set -e
    case "$name" in
      linear) expected=180;;
      loops) expected=138;;
      backedges) expected=67;;
      reuse) expected=202;;
      diamonds) expected=71;;
    esac
    [ "$code" -eq "$expected" ] || fail "$name/$mode returned $code wanted $expected"
    n=$((n+1))
    if [ -n "$REF" ]; then
      "$REF" "$T/$name.kru" "$T/ref-$name-$mode.elf" $flags || fail "reference compile $name/$mode"
      n=$((n+1))
      set +e
      "$T/ref-$name-$mode.elf" >"$T/ref-$name-$mode.out"
      old=$?
      set -e
      [ "$code" -eq "$old" ] || fail "exit mismatch $name/$mode: $code != $old"
      cmp -s "$T/$name-$mode.out" "$T/ref-$name-$mode.out" || fail "stdout mismatch $name/$mode"
      cmp -s "$T/$name-$mode.elf" "$T/ref-$name-$mode.elf" || fail "generated ELF mismatch $name/$mode"
      n=$((n+3))
    fi
  done
done
if command -v readelf >/dev/null 2>&1; then
  readelf -SW "$T/linear-debug.elf" | grep -q '\.debug_frame' || fail 'debug unwinding missing'
  n=$((n+1))
  if readelf -SW "$T/linear-opt.elf" | grep -q '\.debug_frame'; then fail 'unexpected debug frame'; fi
  n=$((n+1))
fi
printf 'R211 adaptive verifier and CFG worklist: %s checks passed\n' "$n"
