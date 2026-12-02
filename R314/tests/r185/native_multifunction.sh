#!/bin/sh
# R185: production native x86-64 multi-function source regression.
# No Python/C/LLVM in the compilation path. Shell is the test harness only.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
WIDE=${KRU_WIDE_BIN:-$ROOT/kru-wide180}
NATIVE=${KRU_NATIVE_BIN:-$ROOT/kru}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
N=0
fail() { echo "FAIL R185: $*" >&2; exit 1; }
compile_run() {
    name=$1; expected=$2
    "$WIDE" "$T/$name.kru" "$T/$name.elf" >"$T/out" 2>"$T/err" || { cat "$T/err" >&2; fail "$name compilation"; }
    set +e; "$T/$name.elf" >/dev/null 2>&1; got=$?; set -e
    [ "$got" -eq "$expected" ] || fail "$name returned $got, expected $expected"
    N=$((N+1))
}
reject() {
    name=$1
    "$WIDE" "$T/$name.kru" "$T/$name.elf" >/dev/null 2>&1 && fail "invalid $name was accepted"
    [ ! -e "$T/$name.elf" ] || fail "invalid $name published an ELF"
    N=$((N+1))
}
cat >"$T/single.kru" <<'KRU'
fn main()->i32 { let z := 9; ret z; }
KRU
compile_run single 9
cat >"$T/forward.kru" <<'KRU'
fn main()->i32 { ret add(11,23); }
fn add(a:i32,b:i32)->i32 { ret a+b; }
KRU
compile_run forward 34
cat >"$T/helper_before_main.kru" <<'KRU'
fn mul(a:i32,b:i32)->i32 { ret a*b; }
fn main()->i32 { ret mul(7,8); }
KRU
compile_run helper_before_main 56
cat >"$T/nested_calls.kru" <<'KRU'
fn main()->i32 { ret twice(add(4,7)); }
fn twice(a:i32)->i32 { ret a+a; }
fn add(a:i32,b:i32)->i32 { ret a+b; }
KRU
compile_run nested_calls 22
cat >"$T/recursion.kru" <<'KRU'
fn fib(n:i32)->i32 {
  if n < 2 { ret n; }
  ret fib(n-1)+fib(n-2);
}
fn main()->i32 { ret fib(10); }
KRU
compile_run recursion 55
cat >"$T/mutual.kru" <<'KRU'
fn main()->i32 { ret even(12); }
fn even(n:i32)->i32 { if n == 0 { ret 1; } ret odd(n-1); }
fn odd(n:i32)->i32 { if n == 0 { ret 0; } ret even(n-1); }
KRU
compile_run mutual 1
cat >"$T/loop_call.kru" <<'KRU'
fn main()->i32 { var i:=0; var sum:=0; while i < 10 { sum+=square(i); i+=1; } ret sum; }
fn square(n:i32)->i32 { ret n*n; }
KRU
compile_run loop_call 29  # 0^2 + ... + 9^2 = 285; exit code 29
cat >"$T/typed.kru" <<'KRU'
fn take(x:i64,y:i64)->i64 { let z:i64 = x * y; ret z+3; }
fn main()->i32 { ret 6; }
KRU
compile_run typed 6
cat >"$T/typed_call.kru" <<'KRU'
fn take(x:i64,y:i64)->i64 { let z:i64 = x * y; ret z+3; }
fn main()->i64 { let z:i64 = take(5,10); ret z+2; }
KRU
compile_run typed_call 55
cat >"$T/call16.kru" <<'KRU'
fn main()->i32 { ret sum16(1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16); }
fn sum16(a:i32,b:i32,c:i32,d:i32,e:i32,f:i32,g:i32,h:i32,i:i32,j:i32,k:i32,l:i32,m:i32,n:i32,o:i32,p:i32)->i32 {
  ret a+b+c+d+e+f+g+h+i+j+k+l+m+n+o+p;
}
KRU
compile_run call16 136
cat >"$T/comments.kru" <<'KRU'
/* comment containing } fn bogus() {} */
fn helper(/* foo */n:i32) -> i32 { /* nested /* } */ */ ret n*n; }
fn main()->i32 { ret helper(9); }
KRU
compile_run comments 81
# Dynamic pressure inside a helper, with multiple functions in one source file.
{
 echo 'fn helper(x:i32)->i32 { var s:=0; var i:=0; while i<2 { i+=1;'
 j=0; while [ "$j" -lt 320 ]; do echo 's+=i;'; j=$((j+1)); done
 echo '} ret s+x; }'
 echo 'fn main()->i32 { ret helper(7); }'
} > "$T/helper_pressure.kru"
compile_run helper_pressure 199 # 320*3+7 mod256
# Normal build must use the verified native-wide fallback, retaining narrow diagnostics.
"$NATIVE" fast-build "$T/helper_pressure.kru" "$T/ordinary.elf" >"$T/out" 2>"$T/err" || { cat "$T/err" >&2; fail 'ordinary fast-build fallback'; }
set +e; "$T/ordinary.elf" >/dev/null 2>&1; got=$?; set -e
[ "$got" -eq 199 ] || fail "ordinary fallback returned $got"
N=$((N+1))
cat >"$T/unknown_fn.kru" <<'KRU'
fn main()->i32 { ret missing(3); }
KRU
reject unknown_fn
cat >"$T/duplicate.kru" <<'KRU'
fn main()->i32 { ret 5; }
fn main()->i32 { ret 6; }
KRU
reject duplicate
cat >"$T/missing_main.kru" <<'KRU'
fn helper()->i32 { ret 3; }
KRU
reject missing_main
cat >"$T/bad_arity.kru" <<'KRU'
fn main()->i32 { ret f(1); }
fn f(x:i32,y:i32)->i32 { ret x+y; }
KRU
reject bad_arity
cat >"$T/bad_type.kru" <<'KRU'
fn main()->i32 { let a:i32 = 2; ret f(a); }
fn f(x:i64)->i32 { ret 3; }
KRU
reject bad_type
cat >"$T/duplicate_param.kru" <<'KRU'
fn main()->i32 { ret f(1,2); }
fn f(x:i32,x:i32)->i32 { ret x; }
KRU
reject duplicate_param
# Backend's 256-function directory boundary, with main declared last.
{
  i=1; while [ "$i" -le 255 ]; do echo "fn f$i()->i32 { ret $i; }"; i=$((i+1)); done
  echo 'fn main()->i32 { ret f255(); }'
} > "$T/functions256.kru"
compile_run functions256 255
{
  i=1; while [ "$i" -le 256 ]; do echo "fn f$i()->i32 { ret 1; }"; i=$((i+1)); done
  echo 'fn main()->i32 { ret 0; }'
} > "$T/functions257.kru"
reject functions257
# Dynamic recursion and a full 16-argument call coexist across functions.
cat > "$T/recursive_calls16.kru" <<'KRU'
fn main()->i32 { ret outer(3); }
fn outer(n:i32)->i32 { if n == 0 {ret sum16(1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16);} ret outer(n-1)+1; }
fn sum16(a:i32,b:i32,c:i32,d:i32,e:i32,f:i32,g:i32,h:i32,i:i32,j:i32,k:i32,l:i32,m:i32,n:i32,o:i32,p:i32)->i32 {ret a+b+c+d+e+f+g+h+i+j+k+l+m+n+o+p;}
KRU
compile_run recursive_calls16 139
cat > "$T/aliases.kru" <<'KRU'
fn main()->usize { ret add(41,3); }
fn add(x:usize,y:usize)->usize { ret x+y; }
KRU
compile_run aliases 44
cat > "$T/isize.kru" <<'KRU'
fn main()->isize { ret diff(38,5); }
fn diff(x:isize,y:isize)->isize { ret x-y; }
KRU
compile_run isize 33
# The original narrow path still compiles the supported language when it fits.
"$NATIVE" build "$T/forward.kru" "$T/normal.elf" >/dev/null 2>"$T/err" || fail 'normal multi-function build'
set +e; "$T/normal.elf" >/dev/null 2>&1; got=$?; set -e
[ "$got" -eq 34 ] || fail 'normal compiler call ABI disagrees'
N=$((N+1))
# A wide call from a helper with more than 254 dynamic source values.
"$NATIVE" check "$T/helper_pressure.kru" >/dev/null 2>"$T/err" || fail 'wide multi-function source check'
N=$((N+1))
# Existing multi-file output must be left untouched after a parse failure.
cp "$T/forward.elf" "$T/sentinel.elf"
"$WIDE" "$T/bad_arity.kru" "$T/sentinel.elf" >/dev/null 2>&1 && fail 'failure overwrote preexisting ELF'
cmp "$T/forward.elf" "$T/sentinel.elf" || fail 'original executable modified'
N=$((N+1))
echo "PASS R185: $N targeted native-source and ordinary-fallback checks"
