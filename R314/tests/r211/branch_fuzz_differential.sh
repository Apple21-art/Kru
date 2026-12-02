#!/bin/sh
# Deterministic branch/loop stress generated with awk. Native compilers only.
# If KRU_R210_REF is set, require identical ELF bytes, return code and stdout.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
BIN=${KRU_R211_BIN:-$ROOT/kru-wide180}
REF=${KRU_R210_REF:-}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
n=0
fail() { printf 'R211 differential failure: %s\n' "$*" >&2; exit 1; }
i=0
while [ "$i" -lt 64 ]; do
 awk -v seed="$i" 'BEGIN {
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
 for mode in opt debug; do
   flags=''
   [ "$mode" = debug ] && flags='--debug'
   rm -f "$T/new.elf" "$T/old.elf"
   "$BIN" "$T/case.kru" "$T/new.elf" $flags >/dev/null || fail "new compile $i/$mode"
   n=$((n+1))
   set +e
   "$T/new.elf" >"$T/new.stdout"
   newcode=$?
   set -e
   n=$((n+1))
   if [ -n "$REF" ]; then
     "$REF" "$T/case.kru" "$T/old.elf" $flags >/dev/null || fail "R210 compile $i/$mode"
     cmp -s "$T/new.elf" "$T/old.elf" || fail "ELF differs $i/$mode"
     n=$((n+2))
     set +e
     "$T/old.elf" >"$T/old.stdout"
     oldcode=$?
     set -e
     [ "$newcode" -eq "$oldcode" ] || fail "return differs $i/$mode"
     cmp -s "$T/new.stdout" "$T/old.stdout" || fail "stdout differs $i/$mode"
     n=$((n+2))
   fi
 done
 i=$((i+1))
done
printf 'R211 deterministic branch/loop stress: %s checks (%s reference)\n' "$n" "${REF:+with}"
