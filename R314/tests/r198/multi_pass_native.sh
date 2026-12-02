#!/bin/sh
# Kru R198: combined CFG, typed integer identities, associative CSE and
# baseline x86-64 constant encoding. Compile exclusively with native Kru.
# A pristine R197 baseline is optional for differential checks and footprint.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
WIDE=${KRU_WIDE_BIN:-"$ROOT/kru-wide180"}
REF=${KRU_R197_REF:-}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
checks=0
pair() {
 name=$1
 rm -f "$T/new.elf" "$T/old.elf" "$T/new.out" "$T/old.out"
 "$WIDE" "$T/$name.kru" "$T/new.elf" || { echo "R198 compile failure: $name" >&2; exit 1; }
 set +e
 "$T/new.elf" >"$T/new.out"
 got=$?
 set -e
 checks=$((checks+1))
 if [ -n "$REF" ]; then
   "$REF" "$T/$name.kru" "$T/old.elf" || { echo "R197 baseline compile failure: $name" >&2; exit 1; }
   set +e
   "$T/old.elf" >"$T/old.out"
   old=$?
   set -e
   if [ "$got" -ne "$old" ] || ! cmp -s "$T/new.out" "$T/old.out"; then
      echo "R198 differential wrong-code: $name: $got instead of $old" >&2
      cat "$T/$name.kru" >&2
      exit 1
   fi
   checks=$((checks+1))
 fi
}
smaller() {
 [ -n "$REF" ] || return 0
 newbytes=$(wc -c <"$T/new.elf")
 oldbytes=$(wc -c <"$T/old.elf")
 [ "$newbytes" -lt "$oldbytes" ] || {
    echo "R198 expected size reduction in $1: $oldbytes => $newbytes" >&2; exit 1;
 }
 printf 'R198 %s: %s -> %s ELF bytes\n' "$1" "$oldbytes" "$newbytes"
 checks=$((checks+1))
}
cat >"$T/zero.kru" <<'KRU'
fn main()->i32 {ret 0;}
KRU
pair zero
[ "$got" -eq 0 ] || exit 1
smaller zero-immediate
cat >"$T/bitwise32.kru" <<'KRU'
fn f(a:i32,b:i32)->i32 {
 let z:i32=0;
 let aa:i32=a&z;
 let ab:i32=a|z;
 let ac:i32=a^z;
 let ad:i32=a&a;
 let ba:i32=b|b;
 let bb:i32=b&b;
 let bc:i32=a^a;
 ret aa+ab+ac+ad+ba+bb+bc;
}
fn main()->i32 {ret f(7,13);}
KRU
pair bitwise32
[ "$got" -eq 47 ] || { echo 'R198 bitwise32 expected 47' >&2; exit 1; }
smaller bitwise32
cat >"$T/bitwise64.kru" <<'KRU'
fn f(a:i64,b:i64)->i64 {
 let z:i64=0;
 let aa:i64=a&z;
 let ab:i64=a|z;
 let ac:i64=a^z;
 let ad:i64=a&a;
 let ba:i64=b|b;
 let bb:i64=b&b;
 let bc:i64=a^a;
 ret aa+ab+ac+ad+ba+bb+bc;
}
fn main()->i32 {if f(7,13)==47 {ret 93;}ret 0;}
KRU
pair bitwise64
[ "$got" -eq 93 ] || { echo 'R198 bitwise64 expected 93' >&2; exit 1; }
smaller bitwise64
cat >"$T/collision.kru" <<'KRU'
fn f(dummy:i32,a:i32,b:i32,c:i32)->i32 {
 let first:i32=a+b;
 let competing:i32=b+c;
 let again:i32=a+b;
 ret first+competing+again;
}
fn main()->i32 {ret f(1,5,6,7);}
KRU
pair collision
[ "$got" -eq 35 ] || { echo 'R198 cache collision expected 35' >&2; exit 1; }
smaller four-way-cse
cat >"$T/control.kru" <<'KRU'
fn f(n:i32,a:i32,b:i32)->i32 {
 let z:i32=0;
 var acc:i32=0; var x:i32=a; var y:i32=b;
 var i:i32=0;
 while i<n {
   let before:i32=x&z;
   let inside:i32=y^z;
   if i<3 {x+=i;} else {y+=i;}
   let after:i32=x|z;
   acc+=before+inside+after;
   i+=1;
 }
 ret acc+x+y;
}
fn main()->i32 {putc(82); ret f(7,4,9);}
KRU
pair control
[ "$(cat "$T/new.out")" = R ] || { echo 'R198 observed I/O missing' >&2; exit 1; }
# Native raw typed Machine: chain of three unconditional jumps. The new CFG
# pass must remove redundant jump instructions through existing reach pruning.
as --64 -o "$T/packet.o" "$ROOT/tests/r198/jump_chain_packet.S"
objcopy --dump-section .rodata="$T/packet.wmach" "$T/packet.o"
rm -f "$T/raw.elf" "$T/raw_old.elf"
"$WIDE" "$T/packet.wmach" "$T/raw.elf"
set +e
"$T/raw.elf"
raw_ret=$?
set -e
[ "$raw_ret" -eq 91 ] || { echo "R198 raw jump chain returned $raw_ret" >&2; exit 1; }
checks=$((checks+1))
if [ -n "$REF" ]; then
 "$REF" "$T/packet.wmach" "$T/raw_old.elf"
 oldbytes=$(wc -c <"$T/raw_old.elf")
 newbytes=$(wc -c <"$T/raw.elf")
 [ "$newbytes" -lt "$oldbytes" ] || { echo 'R198 jump threading not applied' >&2; exit 1; }
 printf 'R198 raw jump-threading: %s -> %s ELF bytes\n' "$oldbytes" "$newbytes"
 checks=$((checks+1))
fi
# Malformed/nonterminating raw CFG packet must be rejected before optimization.
as --64 -o "$T/cycle.o" "$ROOT/tests/r198/cycle_packet.S"
objcopy --dump-section .rodata="$T/cycle.wmach" "$T/cycle.o"
if "$WIDE" "$T/cycle.wmach" "$T/cycle.elf" >"$T/cycle.log" 2>&1; then
  echo "R198 accepted invalid raw cyclic CFG" >&2; exit 1
fi
[ ! -e "$T/cycle.elf" ] || { echo "R198 published invalid raw CFG output" >&2; exit 1; }
checks=$((checks+1))
# Deterministic generated mixed optimization/control-flow programs.
i=1
while [ "$i" -le 84 ]; do
 awk -v seed="$i" 'BEGIN {
   print "fn g(a:i32,b:i32,c:i32)->i32 {"
   print "let z:i32=0; var x:i32=a; var y:i32=b; var v:i32=c; var total:i32=0;"
   for (j=0;j<20;j++) {
      t=(j+seed)%9
      if(t==0) print "let p"j":i32=x&z; total+=p"j";"
      if(t==1) print "let p"j":i32=x|z; total+=p"j";"
      if(t==2) print "let p"j":i32=y^z; total+=p"j";"
      if(t==3) print "let p"j":i32=x+y; total+=p"j";"
      if(t==4) print "let p"j":i32=y+x; total+=p"j";"
      if(t==5) print "x+=3;"
      if(t==6) print "let p"j":i32=v&v; total+=p"j";"
      if(t==7) print "if total<250 {y+=2;} else {v=v^1;}"
      if(t==8) print "let p"j":i32=v^v; total+=p"j";"
   }
   print "var k:i32=0;"
   printf "while k<%d {total+=x|z; if k<%d {x+=k;} else {y=y^k;} k+=1;}\n",seed%6+1,seed%4+1
   print "ret total+x+y+v;}"
   printf "fn main()->i32 {ret g(%d,%d,%d);}\n", seed%17+2,seed%9+3,seed%13+4
 }' > "$T/random.kru"
 pair random
 i=$((i+1))
done
printf 'R198 combined native passes: %s checks passed\n' "$checks"
