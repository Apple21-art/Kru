#!/bin/sh
# R195 x86-64 native GPR location assignment vs. pristine R194 baseline.
# All fixtures compile using Kru's own assembly-native compiler. No C/Python.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
WIDE=${KRU_WIDE_BIN:-"$ROOT/kru-wide180"}
REF=${KRU_R194_REF:-}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
N=0
run_case() {
  name=$1
  "$WIDE" "$T/$name.kru" "$T/$name.elf" 2>"$T/diag" || {
    cat "$T/diag" >&2; echo "FAIL R195 compile $name" >&2; exit 1;
  }
  set +e
  "$T/$name.elf" >"$T/$name.out"; got=$?
  set -e
  if [ -n "$REF" ]; then
    "$REF" "$T/$name.kru" "$T/$name.ref.elf" 2>"$T/diag.ref" || {
      cat "$T/diag.ref" >&2; echo "FAIL R194 reference compile $name" >&2; exit 1;
    }
    set +e
    "$T/$name.ref.elf" >"$T/$name.ref.out"; prior=$?
    set -e
    [ "$got" -eq "$prior" ] || { echo "FAIL $name: status $got vs R194 $prior" >&2; exit 1; }
    cmp "$T/$name.out" "$T/$name.ref.out" || { echo "FAIL output $name" >&2; exit 1; }
    N=$((N+1))
  fi
  N=$((N+1))
}
# Force three independent hot values and call paths. State carried by GPRs
# must survive both direct and recursive SysV calls.
{
 echo 'fn hot(a:i32,b:i32,c:i32,d:i32)->i32 {'
 echo 'var out:i32=0;'
 i=0; while [ "$i" -lt 85 ]; do echo 'out+=a+b+c+d;'; i=$((i+1)); done
 echo 'ret out; }'
 echo 'fn main()->i32 {ret hot(5,7,11,13);}'
} >"$T/hot.kru"
run_case hot
if [ -n "$REF" ]; then
  now=$(wc -c <"$T/hot.elf"); before=$(wc -c <"$T/hot.ref.elf")
  [ "$now" -lt "$before" ] || { echo "FAIL R195 hot artifact did not shrink: $now >= $before" >&2; exit 1; }
  echo "R195 hot source: R194 $before bytes -> R195 $now bytes"
  N=$((N+1))
fi
# Use binary mode because Kru's minimal generated ELF has no section table.
if command -v objdump >/dev/null 2>&1; then
  objdump -D -b binary -mi386:x86-64 -Mintel "$T/hot.elf" >"$T/disasm"
  grep -Eq 'mov[[:space:]]+r14,rax' "$T/disasm" || {
    echo 'FAIL R195 did not assign callee-saved high GPR' >&2; exit 1;
  }
  grep -Eq 'mov[[:space:]]+rbx,rax' "$T/disasm" || {
    echo 'FAIL R195 no RBX assignment' >&2; exit 1;
  }
  grep -Eq 'mov[[:space:]]+r15,rax' "$T/disasm" || {
    echo 'FAIL R195 did not use the third available GPR' >&2; exit 1;
  }
  N=$((N+3))
fi
cat >"$T/loop.kru" <<'KRU'
fn crunch(n:i32,m:i32)->i32 {
 let a:i32=n+3;
 let b:i32=m+7;
 var i:i32=0;
 var s:i32=11;
 while i<90 {
  s+=a+b+i;
  if i<30 {s=s^a;} else {s+=b;}
  i+=1;
 }
 ret s;
}
fn main()->i32 {ret crunch(8,13);}
KRU
run_case loop
cat >"$T/recursion.kru" <<'KRU'
fn recur(n:i32,a:i32,b:i32)->i32 {
 if n<=0 {ret a+b;}
 let k:i32=a+b+n;
 let j:i32=k+a;
 let q:i32=j+b;
 ret recur(n-1,a,b)+k+j+q;
}
fn main()->i32 {ret recur(10,13,17);}
KRU
run_case recursion
cat >"$T/callee_live.kru" <<'KRU'
fn inner(n:i32)->i32 {var i:i32=0; while i<n {i+=1;} ret i;}
fn outer(a:i32,b:i32,c:i32)->i32 {
 var acc:i32=1; var j:i32=0;
 while j<28 { acc+=a+b+c; acc+=inner(j); j+=1; }
 ret acc+a+b+c;
}
fn main()->i32 {ret outer(13,17,19);}
KRU
run_case callee_live
cat >"$T/abi16.kru" <<'KRU'
fn lots(a:i32,b:i32,c:i32,d:i32,e:i32,f:i32,g:i32,h:i32,i:i32,j:i32,k:i32,l:i32,m:i32,n:i32,o:i32,p:i32)->i32 {
 var r:i32=a+b+c+d+e+f+g+h+i+j+k+l+m+n+o+p;
 var t:i32=0;
 while t<17 {r+=a+d+h+p; t+=1;}
 ret r;
}
fn main()->i32 {ret lots(1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16);}
KRU
run_case abi16
cat >"$T/views.kru" <<'KRU'
fn tweak(b:buffer)->i32 {
 let v:buffer=subbuf64(b,1,15);
 let p:i32=set64(v,3,52);
 let q:i32=set64(v,4,53);
 let x:i32=get64(b,4);
 let y:i32=get64(b,5);
 ret x+y;
}
fn main()->i32 {
 let b:buffer=buf64(256);
 let s:i32=tweak(b);
 ret s;
}
KRU
run_case views
# Invalid access must still exit 101, not get optimized into an unchecked read.
cat >"$T/trap.kru" <<'KRU'
fn main()->i32 {let b:buffer=buf64(10); ret get64(b,10);}
KRU
run_case trap
set +e
"$T/trap.elf" >/dev/null; trap_code=$?
set -e
[ "$trap_code" -eq 101 ] || { echo "FAIL R195 bounds trap: $trap_code" >&2; exit 1; }
N=$((N+1))
# 96 differing CFGs with multiple simultaneously-live values and calls.
# This is differential execution, not a proof of full language conformance.
i=1
while [ "$i" -le 96 ]; do
  awk -v seed="$i" 'BEGIN {
    printf "fn work(n:i32,a:i32,b:i32,c:i32)->i32 {\n"
    print "var s:i32=a+b+c+n;"
    print "let anchor:i32=n+23;"
    for (j=1;j<=28;j++) {
      op=(seed+j)%4
      v=(seed*7+j*3)%29+1
      if (op==0) printf "s+=a+%d;\n",v
      if (op==1) printf "s+=b+%d;\n",v
      if (op==2) printf "s-=c-%d;\n",v
      if (op==3) printf "s-=a+%d;\n",v
      if (j%7==0) printf "if s<%d {s+=anchor;} else {s-=n;}\n",(seed+j)*4
    }
    print "ret s+anchor; }"
    printf "fn main()->i32 {ret work(%d,%d,%d,%d);}\n",seed%17,seed%11+1,seed%19+2,seed%7+3
  }' >"$T/diff.kru"
  rm -f "$T/diff.elf" "$T/diff.ref.elf"
  "$WIDE" "$T/diff.kru" "$T/diff.elf" 2>"$T/diag" || {
    cat "$T/diag" >&2; echo "FAIL R195 differential compile $i" >&2; exit 1;
  }
  set +e
  "$T/diff.elf" >"$T/new.out"; got=$?
  set -e
  if [ -n "$REF" ]; then
    "$REF" "$T/diff.kru" "$T/diff.ref.elf" 2>"$T/diag.ref" || {
      cat "$T/diag.ref" >&2; echo "FAIL R194 differential compile $i" >&2; exit 1;
    }
    set +e
    "$T/diff.ref.elf" >"$T/old.out"; prior=$?
    set -e
    [ "$got" -eq "$prior" ] || { echo "FAIL R195 diff $i: $got vs $prior" >&2; exit 1; }
    cmp "$T/new.out" "$T/old.out"
    N=$((N+1))
  fi
  N=$((N+1))
  i=$((i+1))
done
printf 'R195 native physical GPR location assignment: %s checks passed\n' "$N"
