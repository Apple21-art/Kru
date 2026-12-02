#!/bin/sh
# Native-only production compiler: SysV AMD64 mixed XMM/GPR/stack argument
# classification, f64 returns, recursion, DWARF frame offsets and traps.
# POSIX shell/binutils are used by this test harness, not by Kru compilation.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
BIN=${KRU_R205_BIN:-"$ROOT/kru-wide180"}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
n=0
fail(){ echo "R205 FAIL: $*" >&2; exit 1; }
compile_run(){
  case_name=$1; want=$2
  for mode in normal debug baseline combined; do
    rm -f "$T/result.elf"
    case "$mode" in
      normal) "$BIN" "$T/$case_name.kru" "$T/result.elf" || fail "$case_name normal compile";;
      debug) "$BIN" "$T/$case_name.kru" "$T/result.elf" --debug || fail "$case_name debug compile";;
      baseline) "$BIN" "$T/$case_name.kru" "$T/result.elf" --baseline || fail "$case_name baseline compile";;
      combined) "$BIN" "$T/$case_name.kru" "$T/result.elf" --debug --baseline || fail "$case_name combined compile";;
    esac
    set +e
    "$T/result.elf" >"$T/output" 2>"$T/errors"
    got=$?
    set -e
    [ "$got" -eq "$want" ] || fail "$case_name [$mode] status $got != $want"
    n=$((n+1))
  done
}
# Function return uses XMM0; bitcasting preserves sign bit of -0.0 and the
# complete NaN payload even though an arithmetic NaN may be canonicalized.
cat >"$T/roundtrip.kru" <<'KRU'
fn echo(x:f64)->f64 {ret x;}
fn main()->i32 {
 let negative_zero:f64=f64bits(9223372036854775808);
 let payload_nan:f64=f64bits(9221120237041090623);
 if bits64(echo(negative_zero))!=9223372036854775808 {ret 1;}
 if bits64(echo(payload_nan))!=9221120237041090623 {ret 2;}
 ret 78;
}
KRU
compile_run roundtrip 78
# Two independent register banks. The 7th integer and 9th f64 spill to stack
# in source order, even with 16 interleaved source formals.
cat >"$T/interleaved16.kru" <<'KRU'
fn big(a:i32,b:f64,c:i32,d:f64,e:i32,f:f64,g:i32,h:f64,i:i32,j:f64,k:i32,l:f64,m:i32,n:f64,o:f64,p:f64)->i32 {
 if bits64(n)!=4607182418800017408 {ret 1;}
 if bits64(p)!=4611686018427387904 {ret 2;}
 ret m+a+c+e+g+i+k;
}
fn main()->i32 {
 let one:f64=f64bits(4607182418800017408);
 let two:f64=f64bits(4611686018427387904);
 ret big(1,one,2,one,3,one,4,one,5,one,6,one,7,one,one,two);
}
KRU
compile_run interleaved16 28
# All 16 f64 formals: XMM0..7 followed by 8 stack entries; return from
# the final stack argument in XMM0.
cat >"$T/all16floats.kru" <<'KRU'
fn last(a:f64,b:f64,c:f64,d:f64,e:f64,f:f64,g:f64,h:f64,i:f64,j:f64,k:f64,l:f64,m:f64,n:f64,o:f64,p:f64)->f64 {
 ret p;
}
fn main()->i32 {
 let one:f64=f64bits(4607182418800017408);
 let two:f64=f64bits(4611686018427387904);
 if bits64(last(one,one,one,one,one,one,one,one,one,one,one,one,one,one,one,two))==4611686018427387904 {ret 79;}
 ret 1;
}
KRU
compile_run all16floats 79
# Mixed recursion, f64 through XMM0, i32 through GPR and f64 arithmetic.
cat >"$T/recursion.kru" <<'KRU'
fn increment(x:f64, n:i32)->f64 {
 if n==0 {ret x;}
 ret increment(x+float64(1),n-1);
}
fn main()->i32 {
 let one:f64=f64bits(4607182418800017408);
 if bits64(increment(one,3))==4616189618054758400 {ret 80;}
 ret 1;
}
KRU
compile_run recursion 80
# Nested order and independent bank classification during multiple calls.
cat >"$T/forward.kru" <<'KRU'
fn main()->i32 {
 let one:f64=f64bits(4607182418800017408);
 let two:f64=f64bits(4611686018427387904);
 if bits64(addswap(5,one,9,two))==4613937818241073152 {ret 81;}
 ret 1;
}
fn swap(a:f64,b:f64)->f64 {ret a+b;}
fn addswap(x:i32,y:f64,z:i32,w:f64)->f64 {ret swap(y,w);}
KRU
compile_run forward 81
# Mixed scalars with explicit traps have unchanged failure status.
cat >"$T/trap.kru" <<'KRU'
fn bad(x:f64, y:i32)->i64 {ret trunci64(x);}
fn main()->i32 {
 let nan:f64=f64bits(9221120237041090560);
 if bad(nan,1)==1 {ret 1;}
 ret 2;
}
KRU
compile_run trap 101
# Deterministically vary scalar class patterns across all sixteen arguments.
# The generated callee independently checks every value, so register-bank
# misclassification, stack overflow, or argument reordering is observable.
seed=19173
case_number=0
for pattern in 0 65535 21845 43690 255 65280 1 32768; do
  seed=$pattern
  case_number=$((case_number+1))
  file="$T/mixed_${case_number}.kru"
  {
    printf 'fn f('
    i=0
    while [ "$i" -lt 16 ]; do
      [ "$i" -eq 0 ] || printf ','
      bit=$(((seed >> i) & 1))
      if [ "$bit" -eq 1 ]; then type=f64; else type=u64; fi
      printf 'a%s:%s' "$i" "$type"
      i=$((i+1))
    done
    printf ')->i32 {\n'
    i=0
    while [ "$i" -lt 16 ]; do
      value=$((i+1))
      bit=$(((seed >> i) & 1))
      if [ "$bit" -eq 1 ]; then
        printf 'if bits64(a%s)!=bits64(float64u64(%s)) {ret %s;}\n' "$i" "$value" "$((i+1))"
      else
        printf 'if a%s!=%s {ret %s;}\n' "$i" "$value" "$((i+1))"
      fi
      i=$((i+1))
    done
    printf 'ret 97;}\nfn main()->i32 {ret f('
    i=0
    while [ "$i" -lt 16 ]; do
      [ "$i" -eq 0 ] || printf ','
      value=$((i+1))
      bit=$(((seed >> i) & 1))
      if [ "$bit" -eq 1 ]; then printf 'float64u64(%s)' "$value"; else printf '%s' "$value"; fi
      i=$((i+1))
    done
    printf '); }\n'
  } > "$file"
  for mode in normal debug; do
    rm -f "$T/dynamic.elf"
    case "$mode" in
      normal) "$BIN" "$file" "$T/dynamic.elf" || fail "pattern $seed normal compile";;
      debug) "$BIN" "$file" "$T/dynamic.elf" --debug || fail "pattern $seed debug compile";;
    esac
    set +e; "$T/dynamic.elf"; got=$?; set -e
    [ "$got" -eq 97 ] || fail "pattern $seed [$mode] result $got != 97"
    n=$((n+1))
  done
done
# Full-width f64 returns from every XMM and overflow-stack source position.
i=0
while [ "$i" -lt 16 ]; do
  {
    printf 'fn choose('
    j=0
    while [ "$j" -lt 16 ]; do
      [ "$j" -eq 0 ] || printf ','
      printf 'a%s:f64' "$j"
      j=$((j+1))
    done
    printf ')->f64 {ret a%s;}\n' "$i"
    printf 'fn main()->i32 {if bits64(choose('
    j=0
    while [ "$j" -lt 16 ]; do
      [ "$j" -eq 0 ] || printf ','
      printf 'float64u64(%s)' "$((j+1))"
      j=$((j+1))
    done
    printf '))==bits64(float64u64(%s)) {ret 98;} ret 1;}\n' "$((i+1))"
  } > "$T/selected.kru"
  rm -f "$T/selected.elf"
  "$BIN" "$T/selected.kru" "$T/selected.elf" || fail "selected float $i compile"
  set +e; "$T/selected.elf"; got=$?; set -e
  [ "$got" -eq 98 ] || fail "selected float $i result $got != 98"
  n=$((n+1))
  i=$((i+1))
done
# Debug-mode parameter homes remain valid after later locals are allocated;
# validate the ELF DWARF2 block1 expression and actual RBP stack offsets.
rm -f "$T/interleaved.debug.elf"
"$BIN" "$T/interleaved16.kru" "$T/interleaved.debug.elf" --debug
readelf --debug-dump=info "$T/interleaved.debug.elf" >"$T/dwarf"
count=$(grep -c 'DW_AT_location.*DW_OP_breg6' "$T/dwarf" || true)
[ "$count" -ge 16 ] || fail "expected >=16 formal frame locations, got $count"
n=$((n+1))
for offset in '-8' '-16' '-120' '-128'; do
  grep -Fq "DW_OP_breg6 (rbp): $offset)" "$T/dwarf" || fail "missing $offset frame location"
  n=$((n+1))
done
# Generated floating call machinery must use both directions of MOVQ, not
# merely old opaque GPR carriers; no AVX instruction is required.
objdump -d -M intel "$T/interleaved.debug.elf" >"$T/disasm"
grep -Eq 'movq +xmm[0-7],rax' "$T/disasm" || fail 'no XMM input argument transfer'
grep -Eq 'movq +rax,xmm[0-7]' "$T/disasm" || fail 'no XMM formal extraction'
n=$((n+2))
# All scalar arguments remain checked by source frontend: f64 cannot be
# passed where a plain u64 was declared, and no ELF may be published.
cat >"$T/invalid.kru" <<'KRU'
fn f(x:u64)->u64 {ret x;}
fn main()->i32 {let y:f64=float64(5); if f(y)==5 {ret 1;} ret 2;}
KRU
rm -f "$T/invalid.elf"
if "$BIN" "$T/invalid.kru" "$T/invalid.elf" >/dev/null 2>&1 || [ -e "$T/invalid.elf" ]; then
 fail 'accepted mixed-class argument type error'
fi
n=$((n+1))
printf 'R205 SysV f64 ABI and DWARF formal locations: %s checks passed\n' "$n"
