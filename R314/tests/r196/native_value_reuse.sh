#!/bin/sh
# R196 value-granular register reuse and differential execution vs pristine R195.
# Production compilation: only ./kru-wide180. awk/shell test generators are
# development-only and never loaded by a compiled program or compiler.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
WIDE=${KRU_WIDE_BIN:-"$ROOT/kru-wide180"}
REF=${KRU_R195_REF:-}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
N=0
run_case() {
  f=$1
  rm -f "$T/$f.new" "$T/$f.old"
  "$WIDE" "$T/$f.kru" "$T/$f.new" 2>"$T/err" || {
    cat "$T/err" >&2; echo "R196: failed to compile $f" >&2; exit 1;
  }
  set +e
  "$T/$f.new" >"$T/$f.new.out"
  new=$?
  set -e
  if [ -n "$REF" ]; then
    "$REF" "$T/$f.kru" "$T/$f.old" 2>"$T/err" || {
      cat "$T/err" >&2; echo "R196: baseline failed to compile $f" >&2; exit 1;
    }
    set +e
    "$T/$f.old" >"$T/$f.old.out"
    old=$?
    set -e
    [ "$new" -eq "$old" ] || { echo "R196: exit mismatch $f $new vs $old" >&2; exit 1; }
    cmp -s "$T/$f.new.out" "$T/$f.old.out" || { echo "R196: stdout mismatch $f" >&2; exit 1; }
    N=$((N+1))
  fi
  N=$((N+1))
}
# A pair of hot phases, where selected colors and individual values differ.
# The seed pass preserves R195's existing register promotion; later virtual
# values can borrow otherwise-idle physical registers after their lifetimes.
{
  echo 'fn f(a:i32,b:i32,c:i32,d:i32,e:i32)->i32 {'
  echo 'var x:i32=a+b+c+d+e;'
  i=0
  while [ "$i" -lt 90 ]; do echo 'x+=a+b+c+d;'; i=$((i+1)); done
  echo 'var later:i32=17;'
  i=0
  while [ "$i" -lt 30 ]; do echo 'later+=e+1;'; i=$((i+1)); done
  echo 'ret x+later; }'
  echo 'fn main()->i32 {ret f(1,2,3,4,5);}'
} >"$T/phases.kru"
run_case phases
if [ -n "$REF" ]; then
  before=$(wc -c <"$T/phases.old")
  now=$(wc -c <"$T/phases.new")
  [ "$now" -lt "$before" ] || {
    echo "R196: value reuse produced no size improvement: $now vs $before" >&2; exit 1;
  }
  printf 'R196 value-level register sharing: %s -> %s bytes\n' "$before" "$now"
  N=$((N+1))
fi
# R195's original hot-frame size must not regress: this checks that the
# original physical-color selections were retained before additional reuse.
{
  echo 'fn hot(a:i32,b:i32,c:i32,d:i32)->i32 {'
  echo 'var out:i32=0;'
  i=0
  while [ "$i" -lt 85 ]; do echo 'out+=a+b+c+d;'; i=$((i+1)); done
  echo 'ret out; }'
  echo 'fn main()->i32 {ret hot(5,7,11,13);}'
} >"$T/hot.kru"
run_case hot
if [ -n "$REF" ]; then
  before=$(wc -c <"$T/hot.old"); now=$(wc -c <"$T/hot.new")
  [ "$now" -le "$before" ] || { echo "R196: R195 hot regression $before -> $now" >&2; exit 1; }
  N=$((N+1))
fi
# Stress ordered uses, branch/join records, crossing backedges and
# simultaneously-live scalar values. Fixtures are deterministic by seed.
i=1
while [ "$i" -le 160 ]; do
  awk -v seed="$i" 'BEGIN {
    print "fn helper(t:i32)->i32 {ret t*3+7;}"
    print "fn compute(n:i32,a:i32,b:i32,c:i32,d:i32)->i32 {"
    print "var z:i32=n+a+b+c+d;"
    print "let hold:i32=a*7+b*11+c*13+d*17;"
    for (j=1;j<=36;j++) {
      op=(seed*3+j)%5
      v=(seed+j*11)%27+1
      if (op==0) printf "z+=a+%d;\n",v
      if (op==1) printf "z+=b-%d;\n",v
      if (op==2) printf "z=z^(c+%d);\n",v
      if (op==3) printf "z-=d-%d;\n",v
      if (op==4) printf "z=z|(a+%d);\n",v
      if (j%9==0) printf "if z<%d {z+=hold;} else {z-=n;}\n",(seed+j)*7
    }
    print "var k:i32=0;"
    printf "while k<%d {z+=a+b; if k<%d {z+=c;} else {z-=d;} k+=1;}\n", seed%9+3, seed%7+1
    print "z+=helper(n);"
    print "ret z+hold; }"
    printf "fn main()->i32 {ret compute(%d,%d,%d,%d,%d);}\n",seed%13,seed%23+1,seed%29+2,seed%17+3,seed%11+4
  }' >"$T/differential.kru"
  run_case differential
  i=$((i+1))
done
# Check failures continue to trap rather than miscompile or return values.
cat >"$T/bounds.kru" <<'KRU'
fn main()->i32 { let b:buffer=buf64(32); let v:buffer=subbuf64(b,11,16); ret get64(v,16); }
KRU
run_case bounds
set +e
"$T/bounds.new" >/dev/null
code=$?
set -e
[ "$code" -eq 101 ] || { echo "R196: bounds should exit 101, got $code" >&2; exit 1; }
N=$((N+1))
printf 'R196 native value-level register reuse: %s checks passed\n' "$N"
