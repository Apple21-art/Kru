#!/bin/sh
# R194: native x86-64 typed-Machine lifetime-based frame-slot coloring.
# Oracle and Perl are TEST-ONLY; production Kru compilations are freestanding.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
WIDE=${KRU_WIDE_BIN:-$ROOT/kru-wide180}
REF=${KRU_R193_REF:-}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
N=0
compile_case() {
  case_name=$1 expected=$2
  "$WIDE" "$T/$case_name.kru" "$T/$case_name.elf" >"$T/buildout" 2>"$T/builderr" || {
    cat "$T/builderr" >&2; echo "FAIL R194 compile: $case_name" >&2; exit 1;
  }
  set +e
  "$T/$case_name.elf" >"$T/out"
  actual=$?
  set -e
  if [ "$actual" -ne "$expected" ]; then
    echo "FAIL R194 $case_name: $actual != $expected" >&2
    exit 1
  fi
  N=$((N + 1))
  if [ -n "$REF" ]; then
    "$REF" "$T/$case_name.kru" "$T/$case_name.r193.elf" >/dev/null 2>"$T/referenceerr" || {
      cat "$T/referenceerr" >&2; echo "FAIL reference compiler $case_name" >&2; exit 1;
    }
    set +e
    "$T/$case_name.r193.elf" >"$T/refout"
    baseline=$?
    set -e
    [ "$baseline" -eq "$actual" ] || { echo "FAIL mismatch with R193 $case_name" >&2; exit 1; }
    cmp "$T/out" "$T/refout" || { echo "FAIL output mismatch R193 $case_name" >&2; exit 1; }
    N=$((N + 1))
  fi
}
# Collect the largest emitted function's stack reservation. Code and ELF
# prologues are deterministic for this backend; raw-byte matching is a test
# heuristic, not the optimizer's correctness proof.
frame_max() {
  perl -0777 -ne 'my $max=0; while (/\x55\x48\x89\xe5\x48\x81\xec(.{4})/sg) { my $n=unpack("V",$1); $max=$n if $n>$max; } print "$max\n";' "$1"
}
# 500 dependent additions, with a live input but short value lifetimes.
{
  echo 'fn chain(n:i32)->i32 {'
  echo 'let v0:i32=n+1;'
  i=1
  while [ "$i" -lt 500 ]; do
    prior=$((i-1)); echo "let v$i:i32=v$prior+1;"
    i=$((i+1))
  done
  echo 'ret v499; }'
  echo 'fn main()->i32 { ret chain(5); }'
} > "$T/chain.kru"
compile_case chain 249
stack=$(frame_max "$T/chain.elf")
[ "$stack" -le 64 ] || { echo "FAIL R194 chain frame grew to $stack bytes" >&2; exit 1; }
N=$((N+1))
if [ -n "$REF" ]; then
  prev=$(frame_max "$T/chain.r193.elf")
  [ "$prev" -ge 10000 ] || { echo "FAIL surprising R193 reference frame $prev" >&2; exit 1; }
  echo "R194 dependent chain: R193 frame $prev bytes -> R194 frame $stack bytes"
  N=$((N+1))
fi
# Material liveness: 120 values must remain distinct through their later uses.
{
 echo 'fn many(n:i32)->i32 {'
 i=0; while [ "$i" -lt 120 ]; do echo "let v$i:i32=n+$i;"; i=$((i+1)); done
 echo 'var sum:i32=0;'
 i=0; while [ "$i" -lt 120 ]; do echo "sum+=v$i;"; i=$((i+1)); done
 echo 'ret sum; }'
 echo 'fn main()->i32 {ret many(2);}'
} > "$T/many.kru"
compile_case many 212
cat > "$T/join.kru" <<'KRU'
fn chooser(n:i32)->i32 {
 let anchor:i32=n+10;
 var r:i32=0;
 if n<4 {let v:i32=anchor+11; r=v;} else {let w:i32=anchor+21; r=w;}
 ret r+anchor;
}
fn main()->i32 {ret chooser(9);}
KRU
compile_case join 59
cat > "$T/recursion.kru" <<'KRU'
fn fact(n:i32)->i32 {if n<=1 {ret 1;} ret n*fact(n-1);}
fn main()->i32 {ret fact(5);}
KRU
compile_case recursion 120
cat > "$T/loop.kru" <<'KRU'
fn main()->i32 { var i:=0; var sum:=0; while i<10 {sum+=i*i; i+=1;} ret sum; }
KRU
compile_case loop 29
# Backedges cause conservative interval closure; loop-carried values must
# remain correct while dead stack values may still reuse frame locations.
if [ -n "$REF" ]; then
 oldframe=$(frame_max "$T/loop.r193.elf")
 newframe=$(frame_max "$T/loop.elf")
 [ "$newframe" -le "$oldframe" ] || { echo 'FAIL loop stack frame grew' >&2; exit 1; }
 N=$((N+1))
fi
cat > "$T/call16.kru" <<'KRU'
fn main()->i32 {ret sum16(1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16);}
fn sum16(a:i32,b:i32,c:i32,d:i32,e:i32,f:i32,g:i32,h:i32,i:i32,j:i32,k:i32,l:i32,m:i32,n:i32,o:i32,p:i32)->i32 { ret a+b+c+d+e+f+g+h+i+j+k+l+m+n+o+p; }
KRU
compile_case call16 136
# 64 deterministic forward-CFG cases with mixed bit operations. Keep all
# operations in typed i32 range and compare R193 when the reference is set.
i=1
while [ "$i" -le 64 ]; do
  seed=$((i*3+5))
  {
    echo 'fn step(n:i32)->i32 {'
    echo "let anchor:i32=n+$seed;"
    echo 'let v0:i32=n+1;'
    j=1
    while [ "$j" -le 24 ]; do
      prev=$((j-1)); c=$(((seed+j)%23+1))
      case $((j%4)) in
      0) echo "let v$j:i32=v$prev+$c;";;
      1) echo "let v$j:i32=v$prev^$c;";;
      2) echo "let v$j:i32=v$prev-$c;";;
      3) echo "let v$j:i32=v$prev|$c;";;
      esac
      j=$((j+1))
    done
    echo "if n<$((i%17)) { ret v24+anchor; }"
    echo 'ret v24-anchor; }'
    echo "fn main()->i32 {ret step($((i%21)));}"
  } > "$T/differential.kru"
  "$WIDE" "$T/differential.kru" "$T/diff-new.elf" >/dev/null 2>"$T/builderr" || {
    cat "$T/builderr" >&2; echo "FAIL forward-CFG fixture $i" >&2; exit 1;
  }
  if [ -n "$REF" ]; then
    "$REF" "$T/differential.kru" "$T/diff-old.elf" >/dev/null 2>"$T/referenceerr" || {
      cat "$T/referenceerr" >&2; echo "FAIL R193 fixture $i" >&2; exit 1;
    }
    set +e
    "$T/diff-new.elf" >"$T/new.out"; got=$?
    "$T/diff-old.elf" >"$T/old.out"; wanted=$?
    set -e
    [ "$got" -eq "$wanted" ] || { echo "FAIL R194/R193 differential fixture $i: $got vs $wanted" >&2; exit 1; }
    cmp "$T/new.out" "$T/old.out"
  else
    "$T/diff-new.elf" > /dev/null || true
  fi
  rm -f "$T/diff-new.elf" "$T/diff-old.elf"
  N=$((N+1))
  i=$((i+1))
done
printf 'R194 native lifetime-based frame coloring: %s checks passed\n' "$N"
