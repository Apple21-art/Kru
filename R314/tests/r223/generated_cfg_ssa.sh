#!/bin/sh
# Deterministic generated branch/loop SSA differential. Python is a test oracle only.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
BIN=${KRU_R223_BIN:-$ROOT/kru-wide180}
REF=${KRU_R222_REF:-}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
n=0
seed=0
while [ "$seed" -lt 24 ]; do
  awk -v seed="$seed" 'BEGIN {
    s=seed*109+211;
    print "fn f(seed:i32)->i32 {var x:i32=seed; var i:i32=0; while i<3 {";
    for(j=0;j<12+seed*2;j++) {
      s=(s*109+89)%10007;
      value=1+s%99;
      if (j%3==0) print "if (x&1)==0 {x=x+"value";} else {x=x+"(j%11)";}";
      else if(j%3==1) print "if x>"(20+j%31)" {x=x^"value";} else {x=x-"(j%17)";}";
      else print "x=x+"value";";
    }
    print "i+=1;} ret x;}";
    print "fn main()->i32 {ret f("(seed*7%100)");}";
  }' > "$T/case.kru"
  rm -f "$T/source.ir" "$T/source.krssa" "$T/new.elf" "$T/ref.elf"
  "$BIN" "$T/case.kru" "$T/source.ir" --emit-ir || exit 1
  "$BIN" "$T/source.ir" "$T/source.krssa" --emit-ssa || exit 1
  python3 "$ROOT/tests/r223/ssa_oracle.py" "$T/source.ir" "$T/source.krssa" >/dev/null || exit 1
  "$BIN" "$T/case.kru" "$T/new.elf" --legacy || exit 1
  n=$((n+4))
  if [ -n "$REF" ]; then
    "$REF" "$T/case.kru" "$T/ref.elf" || exit 1
    cmp -s "$T/ref.elf" "$T/new.elf" || { echo "SSA regression altered source ELF (seed $seed)" >&2; exit 1; }
    n=$((n+2))
  fi
  seed=$((seed+1))
done
printf 'R223 deterministic generated CFG SSA: %s checks passed\n' "$n"
