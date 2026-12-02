#!/bin/sh
# R197 assembly-native basic-block common-subexpression elimination.
# Differential reference: KRU_R196_REF=/path/to/R196/kru-wide180
# Deterministic generation is development-only; generated programs are ELF64.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
WIDE=${KRU_WIDE_BIN:-"$ROOT/kru-wide180"}
REF=${KRU_R196_REF:-}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
checks=0
pair() {
 name=$1
 rm -f "$T/new.elf" "$T/base.elf" "$T/new.out" "$T/base.out"
 "$WIDE" "$T/$name.kru" "$T/new.elf"
 set +e
 "$T/new.elf" >"$T/new.out" 2>/dev/null
 got=$?
 set -e
 if [ -n "$REF" ]; then
   "$REF" "$T/$name.kru" "$T/base.elf"
   set +e
   "$T/base.elf" >"$T/base.out" 2>/dev/null
   expected=$?
   set -e
   if [ "$got" -ne "$expected" ] || ! cmp -s "$T/new.out" "$T/base.out"; then
     echo "R197 wrong code: $name exits $got / $expected" >&2
     cat "$T/$name.kru" >&2
     exit 1
   fi
   checks=$((checks+1))
 fi
 checks=$((checks+1))
}
# 80 repeated nonconstant expressions: the canonical positive fixture.
{
  echo 'fn f(a:i32,b:i32)->i32 {var sum:i32=0;'
  i=0
  while [ "$i" -lt 80 ]; do echo 'sum+=a+b;'; i=$((i+1)); done
  echo 'ret sum;}'
  echo 'fn main()->i32 {ret f(2,3);}'
} >"$T/repeated.kru"
pair repeated
[ "$got" -eq 144 ] || { echo "R197 positive fixture: $got" >&2; exit 1; }
checks=$((checks+1))
if [ -n "$REF" ]; then
  newbytes=$(wc -c <"$T/new.elf")
  oldbytes=$(wc -c <"$T/base.elf")
  [ "$newbytes" -lt "$oldbytes" ] || { echo "R197 no size reduction: $oldbytes -> $newbytes" >&2; exit 1; }
  printf 'R197 repeated expression: %s -> %s bytes\n' "$oldbytes" "$newbytes"
  checks=$((checks+1))
fi
# No false reuse when a source variable or the cached result is overwritten.
cat >"$T/mutable.kru" <<'KRU'
fn f(a:i32,b:i32)->i32 {
 var x:i32=a; var y:i32=b;
 let a0:i32=x+y;
 let a1:i32=x+y;
 x+=10;
 let a2:i32=x+y;
 y+=20;
 let a3:i32=x+y;
 let a4:i32=x+y;
 ret a0+a1+a2+a3+a4;
}
fn main()->i32 {ret f(3,5);}
KRU
pair mutable
[ "$got" -eq 110 ] || { echo "R197 mutable fixture: $got" >&2; exit 1; }
checks=$((checks+1))
# Canonicalize only valid commutative operators: a+b and b+a share a fact.
cat >"$T/commutative.kru" <<'KRU'
fn f(a:i32,b:i32)->i32 {
 let one:i32=a+b;
 let two:i32=b+a;
 let three:i32=b+a;
 ret one+two+three;
}
fn main()->i32 {ret f(9,11);}
KRU
pair commutative
[ "$got" -eq 60 ] || { echo "R197 commutative fixture: $got" >&2; exit 1; }
checks=$((checks+1))
# Branch diamonds and loop-carried defs block unsound cross-edge CSE.
cat >"$T/branches.kru" <<'KRU'
fn f(n:i32,a:i32,b:i32)->i32 {
 var x:i32=a; var y:i32=b; var sum:i32=0; var i:i32=0;
 while i<n {
   let t:i32=x+y;
   if i<3 {x+=i+2;} else {y+=i+1;}
   let u:i32=x+y;
   sum+=t+u;
   i+=1;
 }
 ret sum;
}
fn main()->i32 {ret f(7,4,9);}
KRU
pair branches
# Side effects, calls and recursion remain barriers.
cat >"$T/calls.kru" <<'KRU'
fn g(a:i32,b:i32)->i32 {let x:i32=a+b; let y:i32=a+b; ret x+y;}
fn f(n:i32,a:i32,b:i32)->i32 {
 let x:i32=a+b;
 if n<=0 {ret g(a,b)+x;}
 let y:i32=a+b;
 ret g(x,y)+f(n-1,a+1,b);
}
fn main()->i32 {putc(65); ret f(4,1,2);}
KRU
pair calls
# Checked exceptions must NOT be CSE'd away.
cat >"$T/trap.kru" <<'KRU'
fn main()->i32 {
 let x:i32=14; let y:i32=0;
 let z:i32=x/y;
 let v:i32=x/y;
 ret z+v;
}
KRU
pair trap
[ "$got" -eq 101 ] || { echo "R197 checked divide trap lost ($got)" >&2; exit 1; }
checks=$((checks+1))
# Deterministic mixed control flow/operand version changes. Test 120 programs.
i=1
while [ "$i" -le 120 ]; do
  awk -v seed="$i" 'BEGIN {
    print "fn h(t:i32)->i32 {ret t*3+1;}"
    print "fn f(n:i32,a:i32,b:i32,c:i32)->i32 {"
    print "var x:i32=a; var y:i32=b; var z:i32=c; var sum:i32=0;"
    for (j=0;j<28;j++) {
       k=(j+seed)%7
       if (k==0) print "let t" j ":i32=x+y; sum+=t" j ";"
       if (k==1) print "let t" j ":i32=x+y; sum+=t" j ";"
       if (k==2) print "x+=n+1;"
       if (k==3) print "let t" j ":i32=x^z; sum+=t" j ";"
       if (k==4) print "y+=a-2;"
       if (k==5) print "if sum<300 {z+=2;} else {z-=3;}"
       if (k==6) print "let t" j ":i32=x+y; sum+=t" j ";"
    }
    print "var k:i32=0;"
    printf "while k<%d {sum+=x+y; if k<%d {x+=k;} else {y+=k;} k+=1;}\n", seed%7+2, seed%5+1
    print "ret sum+h(n); }"
    printf "fn main()->i32 {ret f(%d,%d,%d,%d);}\n",seed%12+1,seed%7+3,seed%11+6,seed%9+2
  }' >"$T/random.kru"
  pair random
  i=$((i+1))
done
printf 'R197 native block CSE: %s checks passed\n' "$checks"
