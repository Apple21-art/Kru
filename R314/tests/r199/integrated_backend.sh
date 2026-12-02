#!/bin/sh
# R199: leaf caller-saved GPR bank, interval order, and x86-64 compact frames.
# Entire production compilation path is the native Kru executable.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
WIDE=${KRU_WIDE_BIN:-"$ROOT/kru-wide180"}
REF=${KRU_R198_REF:-}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
N=0
pair() {
 case_name=$1
 expected=$2
 rm -f "$T/new.elf" "$T/old.elf" "$T/new.out" "$T/old.out"
 "$WIDE" "$T/$case_name.kru" "$T/new.elf" 2>"$T/err" || { cat "$T/err" >&2; echo "R199 compile failed: $case_name" >&2; exit 1; }
 set +e
 "$T/new.elf" >"$T/new.out"; got=$?
 set -e
 [ "$got" -eq "$expected" ] || { echo "R199 wrong result: $case_name: $got != $expected" >&2; exit 1; }
 N=$((N+1))
 if [ -n "$REF" ]; then
  "$REF" "$T/$case_name.kru" "$T/old.elf" 2>"$T/ref.err" || { cat "$T/ref.err" >&2; echo "R198 baseline failed $case_name" >&2; exit 1; }
  set +e
  "$T/old.elf" >"$T/old.out"; old=$?
  set -e
  [ "$got" -eq "$old" ] && cmp -s "$T/new.out" "$T/old.out" || {
   echo "R199 vs R198 mismatch: $case_name ($got vs $old)" >&2
   cat "$T/$case_name.kru" >&2
   exit 1
  }
  N=$((N+1))
 fi
}
# Pure leaf with 6 independent inputs; R10 and R11 must actually be assigned.
{
 echo 'fn hot(a:i32,b:i32,c:i32,d:i32,e:i32,f:i32)->i32 {'
 echo 'var s:i32=0;'
 i=0; while [ "$i" -lt 110 ]; do echo 's+=a+b+c+d+e+f;'; i=$((i+1)); done
 echo 'ret s;}'
 echo 'fn main()->i32 {ret hot(1,2,3,4,5,6);}'
} > "$T/hot.kru"
pair hot 6
if command -v objdump >/dev/null 2>&1; then
 objdump -D -b binary -mi386:x86-64 -Mintel "$T/new.elf" >"$T/asm"
 grep -Eq 'mov[[:space:]]+r10,rax' "$T/asm" || { echo 'R199 R10 not used' >&2; exit 1; }
 grep -Eq 'mov[[:space:]]+r11,rax' "$T/asm" || { echo 'R199 R11 not used' >&2; exit 1; }
 N=$((N+2))
fi
if [ -n "$REF" ]; then
 newbytes=$(wc -c <"$T/new.elf")
 oldbytes=$(wc -c <"$T/old.elf")
 [ "$newbytes" -lt "$oldbytes" ] || { echo 'R199 no expected hot-leaf size win' >&2; exit 1; }
 echo "R199 6-input hot leaf: $oldbytes -> $newbytes ELF bytes"
 N=$((N+1))
fi
# Syscalls and calls MUST exclude the volatile extension, even with hot values.
{
 echo 'fn effect(a:i32,b:i32,c:i32,d:i32,e:i32,f:i32)->i32 {'
 echo 'let b0:buffer=buf64(64); let view:buffer=subbuf64(b0,5,20);'
 echo 'let okay:i32=set64(view,1,81);'
 echo 'var s:i32=0;'
 i=0; while [ "$i" -lt 50 ]; do echo 's+=a+b+c+d+e+f;'; i=$((i+1)); done
 echo 'putc(90); ret get64(b0,6)+s+okay;}'
 echo 'fn main()->i32 {ret effect(1,2,3,4,5,6);}'
} > "$T/effect.kru"
# 50 * 21 + 81 = 1131 => exit 107
pair effect 107
[ "$(cat "$T/new.out")" = 'Z' ] || { echo 'R199 effect output missing' >&2; exit 1; }
if command -v objdump >/dev/null 2>&1; then
 objdump -D -b binary -mi386:x86-64 -Mintel "$T/new.elf" >"$T/asm"
 if grep -Eq 'mov[[:space:]]+r1[01],rax' "$T/asm"; then
  echo 'R199 unsound caller-saved assignment in effectful function' >&2; exit 1
 fi
 N=$((N+1))
fi
# 16 stack/register SysV args with call and recursion, including trap side paths.
cat >"$T/abi16.kru" <<'KRU'
fn mix(a:i32,b:i32,c:i32,d:i32,e:i32,f:i32,g:i32,h:i32,i:i32,j:i32,k:i32,l:i32,m:i32,n:i32,o:i32,p:i32)->i32 {
 var sum:i32=a+b+c+d+e+f+g+h+i+j+k+l+m+n+o+p;
 var q:i32=0;
 while q<20 {sum+=a+c+e+g+i+k+m+o; q+=1;}
 ret sum;
}
fn main()->i32 {ret mix(1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16);}
KRU
# 136 + 20*(1+3+5+7+9+11+13+15) = 1416 => exit 136
pair abi16 136
cat >"$T/recursion.kru" <<'KRU'
fn f(n:i32,a:i32,b:i32)->i32 {
 if n<=1 {ret a+b;}
 let x:i32=a+b+n;
 ret f(n-1,a,b)+x;
}
fn main()->i32 {ret f(8,4,7);}
KRU
pair recursion 123
cat >"$T/bounds.kru" <<'KRU'
fn main()->i32 {let b:buffer=buf64(7); let v:buffer=subbuf64(b,3,4); ret get64(v,4);}
KRU
pair bounds 101
# Typed 64-bit mixed integer leaf with two phases and loop-carried state.
cat >"$T/wide.kru" <<'KRU'
fn calc(n:i64,a:i64,b:i64,c:i64,d:i64,e:i64)->i64 {
 var s:i64=0; var x:i64=0;
 while x<30 {s+=a+b+c+d+e+n; x+=1;}
 ret s;
}
fn main()->i32 {if calc(1,2,3,4,5,6)==630 {ret 77;} ret 0;}
KRU
pair wide 77
# 100 deterministic CFGs with branch joins, repeated writes, calls and long
# integer chains. All behavior checked against the unmodified R198 compiler.
i=1
while [ "$i" -le 100 ]; do
 awk -v seed="$i" 'BEGIN {
  print "fn leaf(a:i32,b:i32,c:i32,d:i32,e:i32,f:i32)->i32 {"
  print "var sum:i32=0; var n:i32=0;"
  for(j=0;j<34;j++) {
    k=(j+seed)%6
    if(k==0)print "sum+=a+b+c+d+e+f;"
    if(k==1)print "sum+=a*b;"
    if(k==2)print "if sum<400 {sum+=c+d;} else {sum-=e+f;}"
    if(k==3)print "sum=sum^(n+"(j%7)");"
    if(k==4)print "n+=1;"
    if(k==5)print "sum+=d+f;"
  }
  print "ret sum; }"
  print "fn main()->i32 {"
  printf "ret leaf(%d,%d,%d,%d,%d,%d);}\n", seed%7+1,seed%11+2,seed%5+3,seed%13+4,seed%9+5,seed%17+6
 }' >"$T/generated.kru"
 rm -f "$T/new.elf" "$T/old.elf" "$T/new.out" "$T/old.out"
 "$WIDE" "$T/generated.kru" "$T/new.elf" 2>"$T/err" || { cat "$T/err" >&2; echo "R199 generated compile failed $i" >&2; exit 1; }
 set +e
 "$T/new.elf" >"$T/new.out"; got=$?
 set -e
 N=$((N+1))
 if [ -n "$REF" ]; then
  "$REF" "$T/generated.kru" "$T/old.elf" 2>"$T/ref.err" || { cat "$T/ref.err" >&2; echo "R198 generated compile failed $i" >&2; exit 1; }
  set +e
  "$T/old.elf" >"$T/old.out"; old=$?
  set -e
  [ "$old" -eq "$got" ] && cmp -s "$T/old.out" "$T/new.out" || {
   echo "R199 generated wrong code seed $i: $got vs $old" >&2; cat "$T/generated.kru" >&2; exit 1;
  }
  N=$((N+1))
 fi
 i=$((i+1))
done
printf 'R199 integrated backend: %s checks passed\n' "$N"
