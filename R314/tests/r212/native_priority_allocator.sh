#!/bin/sh
# R212: high-pressure, no-96-cap GPR allocation with a priority heap and
# per-register occupancy. All compilation is native assembly, awk is test-only.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
BIN=${KRU_R212_BIN:-"$ROOT/kru-wide180"}
REF=${KRU_R211_REF:-}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
n=0
fail() { echo "R212 allocator FAIL: $*" >&2; exit 1; }
# >96 hot candidate values, with alternation between short intervals and
# long-lived state. Most values have repeated uses so are not simple constants.
awk -v n=180 -v reps=12 'BEGIN {
 print "fn mix(seed:i32)->i32 {var sum:i32=seed;";
 for(i=0;i<n;i++) {
   printf "var a%d:i32=sum+seed+%d;\n",i,i+3;
   for(j=0;j<reps;j++) printf "a%d=a%d+(seed&%d)+%d;\n",i,i,1+(j%7),j+2;
   printf "if (a%d&1)==0 {sum=sum^a%d;} else {sum=sum+a%d;}\n",i,i,i;
 }
 print "ret sum;}";
 print "fn main()->i32 {ret mix(7);}";
}' >"$T/pressure.kru"
# Include a large function *before* the high-pressure function to catch
# global-vs-local instruction ordinals and base-address arithmetic errors.
awk 'BEGIN {
 print "fn pad(x:i32)->i32 {var y:i32=x;";
 for(i=0;i<1450;i++) print "y=y+1;";
 print "ret y;}";
 print "fn work(x:i32)->i32 {var s:i32=x;";
 for(i=0;i<110;i++) {
   printf "var t%d:i32=s+%d;\n",i,i+1;
   for(j=0;j<12;j++) printf "t%d=t%d+(x&7);\n",i,i;
   printf "s=s+t%d;\n",i;
 }
 print "ret s;}";
 print "fn main()->i32 {return pad(4)+work(7);}";
}' | sed 's/return /ret /' >"$T/shifted.kru"
# High simultaneous pressure with values live across joins and loop backs.
awk 'BEGIN {
 print "fn work(x:i32)->i32 {var sum:i32=x;var loop:i32=0;";
 for(i=0;i<80;i++) printf "var v%d:i32=x+%d;\n",i,i+1;
 print "while loop<8 {";
 for(i=0;i<80;i++) printf "if (loop&1)==0 {v%d=v%d+%d;} else {v%d=v%d^x;}\n",i,i,i+1,i,i;
 print "loop+=1;}";
 for(i=0;i<80;i++) printf "sum=sum+v%d;\n",i;
 print "ret sum;} fn main()->i32 {ret work(9);}";
}' >"$T/loops.kru"
cat >"$T/abi.kru" <<'KRU'
fn fp(a:f64,b:f64,c:i32)->f64 { if c==0 {ret a+b;} ret fp(a+float64(1),b,c-1); }
fn f(a:i32,b:i32,c:i32,d:i32,e:i32,f:i32,g:i32,h:i32,i:i32,j:i32,k:i32,l:i32,m:i32,n:i32,o:i32,p:i32)->i32 {
  var s:i32=a+b+c+d+e+f+g+h+i+j+k+l+m+n+o+p;
  if a==2 {ret s+1;} ret s;
}
fn main()->i32 {let v:f64=fp(f64bits(4609434218613702656),f64bits(4612811918334230528),3); if v==float64(7) {ret f(1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16);} ret 33;}
KRU
for fixture in pressure shifted loops abi; do
  for mode in opt debug baseline combined; do
    flags=''
    case "$mode" in debug) flags='--debug';; baseline) flags='--baseline';; combined) flags='--debug --baseline';; esac
    "$BIN" "$T/$fixture.kru" "$T/new.elf" $flags || fail "compilation $fixture/$mode"
    n=$((n+1))
    set +e
    "$T/new.elf" >"$T/new.out"
    new=$?
    set -e
    [ "$new" -ne 139 ] || fail "segmentation fault $fixture/$mode"
    n=$((n+1))
    if [ "$fixture" = pressure ]; then
      [ "$new" -eq 188 ] || fail "pressure expected 188, got $new"
      n=$((n+1))
    fi
    if [ -n "$REF" ]; then
      "$REF" "$T/$fixture.kru" "$T/old.elf" $flags || fail "reference compilation $fixture/$mode"
      n=$((n+1))
      set +e
      "$T/old.elf" >"$T/old.out"
      old=$?
      set -e
      [ "$new" -eq "$old" ] || fail "return changed $fixture/$mode: $new vs $old"
      n=$((n+1))
      cmp -s "$T/new.out" "$T/old.out" || fail "stdout changed $fixture/$mode"
      n=$((n+1))
      if [ "$fixture" = pressure ] && [ "$mode" = opt ]; then
        before=$(wc -c <"$T/old.elf")
        after=$(wc -c <"$T/new.elf")
        [ "$after" -lt "$before" ] || fail "priority allocation did not shrink pressure ELF ($before -> $after)"
        printf 'R212 high pressure ELF: %s -> %s bytes\n' "$before" "$after"
        n=$((n+1))
      fi
    fi
    rm -f "$T/old.elf" "$T/new.elf" "$T/new.out" "$T/old.out"
  done
done
# Type and out-of-bounds errors must remain fail-closed and never publish ELF.
cat >"$T/bad.kru" <<'KRU'
fn main()->i32 {let b:buffer=buf64(10); return get64(b,11);}
KRU
sed -i 's/return /ret /' "$T/bad.kru"
"$BIN" "$T/bad.kru" "$T/fail.elf" || fail 'compile runtime trap fixture'
set +e
"$T/fail.elf" >/dev/null
code=$?
set -e
[ "$code" -eq 101 ] || fail "bounds trap was $code"
n=$((n+1))
cat >"$T/badtype.kru" <<'KRU'
fn main()->i32 {let x:f64=1.0; ret x;}
KRU
if "$BIN" "$T/badtype.kru" "$T/invalid.elf" >/dev/null 2>&1; then fail 'invalid type accepted'; fi
[ ! -e "$T/invalid.elf" ] || fail 'invalid ELF published'
n=$((n+1))
printf 'R212 high-pressure allocation, shifted functions, loops, mixed ABI, fail-closed: %s checks passed\n' "$n"
