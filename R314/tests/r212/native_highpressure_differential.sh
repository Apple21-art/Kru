#!/bin/sh
# R212 deterministic native allocation differential: 32 seeds x 2 modes,
# deliberately above the previous 96-hot-candidate total cap.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
NEW=${KRU_R212_BIN:-"$ROOT/kru-wide180"}
OLD=${KRU_R211_REF:-}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
checks=0
fail() { printf 'R212 seeded differential FAIL: %s\n' "$*" >&2; exit 1; }
i=0
while [ "$i" -lt 32 ]; do
  awk -v seed="$i" 'BEGIN {
    print "fn pad(n:i32)->i32 {var p:i32=n;";
    for(k=0;k<seed*19+1;k++) print "p=p+1;";
    print "ret p;}";
    print "fn calc(n:i32)->i32 {var sum:i32=n;";
    for(k=0;k<112+(seed%47);k++) {
      printf "var tmp%d:i32=sum+n+%d;\n",k,(k*17+seed)%127+1;
      for(j=0;j<8+(seed%4);j++) {
        a=1+((seed*13+k*5+j)%31);
        if ((j+seed)%3==0) printf "tmp%d=tmp%d^(n+%d);\n",k,k,a;
        else printf "tmp%d=tmp%d+(n&%d)+%d;\n",k,k,a,j;
      }
      if (k%3==0) printf "if (tmp%d&1)==0 {sum=sum^tmp%d;} else {sum=sum+tmp%d;}\n",k,k,k;
      else printf "sum=sum+tmp%d;\n",k;
    }
    print "ret sum;}";
    printf "fn main()->i32 {ret calc(pad(%d));}\n",seed+3;
  }' > "$T/input.kru"
  for mode in opt baseline; do
    flag=''
    [ "$mode" = baseline ] && flag='--baseline'
    "$NEW" "$T/input.kru" "$T/new.elf" $flag || fail "compile new $i/$mode"
    checks=$((checks+1))
    set +e
    "$T/new.elf" > "$T/new.out"
    code=$?
    set -e
    [ "$code" -ne 139 ] || fail "segfault $i/$mode"
    checks=$((checks+1))
    if [ -n "$OLD" ]; then
      "$OLD" "$T/input.kru" "$T/old.elf" $flag || fail "reference compile $i/$mode"
      checks=$((checks+1))
      set +e
      "$T/old.elf" > "$T/old.out"
      other=$?
      set -e
      [ "$code" -eq "$other" ] || fail "exit differs $i/$mode: $code != $other"
      checks=$((checks+1))
      cmp -s "$T/new.out" "$T/old.out" || fail "stdout differs $i/$mode"
      checks=$((checks+1))
    fi
    rm -f "$T/new.elf" "$T/old.elf"
  done
  i=$((i+1))
done
printf 'R212 native seeded high-pressure differential: %s checks passed\n' "$checks"
