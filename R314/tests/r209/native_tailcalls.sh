#!/bin/sh
# R209 scalar SysV tail calls: mixed banks, stack reuse, DWARF gating,
# non-tail calls and fallback where the incoming stack is insufficient.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
BIN=${KRU_R209_BIN:-"$ROOT/kru-wide180"}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
n=0
fail(){ echo "R209 FAIL: $*" >&2; exit 1; }
cat >"$T/simple.kru" <<'KRU'
fn rec(n:i32,a:i32,b:i32)->i32 {if n==0 {ret a+b;} ret rec(n-1,a+1,b+1);}
fn main()->i32 {ret rec(80,3,7);}
KRU
cat >"$T/stack16.kru" <<'KRU'
fn rec(a:i32,b:i32,c:i32,d:i32,e:i32,f:i32,g:i32,h:i32,i:i32,j:i32,k:i32,l:i32,m:i32,n:i32,o:i32,p:i32)->i32 {
 if a==0 {ret b+c+d+e+f+g+h+i+j+k+l+m+n+o+p;}
 ret rec(a-1,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p);
}
fn main()->i32 {ret rec(80,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15);}
KRU
cat >"$T/mixed.kru" <<'KRU'
fn work(a:i32,b:f64,c:i32,d:f64,e:i32,f:f64,g:i32,h:f64,i:i32,j:f64,k:i32,l:f64,m:i32,n:f64,o:f64,p:f64)->f64 {
 if m==0 {ret p;}
 ret work(a,b,c,d,e,f,g,h,i,j,k,l,m-1,n,o,p+float64(1));
}
fn main()->i32 {
 let one:f64=f64bits(4607182418800017408);
 let two:f64=f64bits(4611686018427387904);
 if bits64(work(1,one,2,one,3,one,4,one,5,one,6,one,80,one,one,two))==4635470653959438336 {ret 209;}
 ret 1;
}
KRU
cat >"$T/cross_stack.kru" <<'KRU'
fn leaf(a:i32,b:i32,c:i32,d:i32,e:i32,f:i32,g:i32,h:i32,i:i32,j:i32,k:i32,l:i32,m:i32,n:i32,o:i32,p:i32)->i32 {ret a+b+p;}
fn wrap(a:i32,b:i32,c:i32,d:i32,e:i32,f:i32,g:i32,h:i32,i:i32,j:i32,k:i32,l:i32,m:i32,n:i32,o:i32,p:i32)->i32 {
 ret leaf(p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a);
}
fn main()->i32 {ret wrap(1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16);}
KRU
cat >"$T/insufficient.kru" <<'KRU'
fn many(a:i32,b:i32,c:i32,d:i32,e:i32,f:i32,g:i32,h:i32,i:i32,j:i32,k:i32,l:i32,m:i32,n:i32,o:i32,p:i32)->i32 {ret a+p;}
fn small()->i32 {ret many(1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16);}
fn main()->i32 {ret small();}
KRU
cat >"$T/nontail.kru" <<'KRU'
fn rec(n:i32)->i32 {if n==0 {ret 0;} ret rec(n-1)+1;}
fn main()->i32 {ret rec(24);}
KRU
cat >"$T/floatbits.kru" <<'KRU'
fn original(x:f64)->f64 {ret x;}
fn tail(x:f64)->f64 {ret original(x);}
fn main()->i32 {if bits64(tail(f64bits(9221120237041090623)))==9221120237041090623 {ret 209;} ret 1;}
KRU
cat >"$T/fenv.kru" <<'KRU'
fn fenvread()->i32 {ret fpgetround();}
fn fenvtail()->i32 {ret fenvread();}
fn main()->i32 {let old:i32=fpsetround(2); ret fenvtail();}
KRU
# Independently calculated binary64 bits for 82.0.
# The reference is a frozen test vector, not calculated by Kru itself.
mode_run(){
  case_name=$1; expected=$2; mode=$3
  opts=
  case "$mode" in
    debug) opts=--debug;;
    baseline) opts=--baseline;;
    combined) opts='--debug --baseline';;
  esac
  "$BIN" "$T/$case_name.kru" "$T/$case_name-$mode.elf" $opts || fail "$case_name compilation ($mode)"
  n=$((n+1))
  set +e
  "$T/$case_name-$mode.elf" >"$T/out" 2>"$T/err"
  result=$?
  set -e
  [ "$result" -eq "$expected" ] || fail "$case_name in $mode returned $result not $expected: $(cat "$T/err")"
  [ ! -s "$T/out" ] || fail "$case_name unexpectedly wrote to stdout"
  n=$((n+1))
}
for mode in opt debug baseline combined; do
  mode_run simple 170 "$mode"
  mode_run stack16 120 "$mode"
  mode_run mixed 209 "$mode"
  mode_run cross_stack 32 "$mode"
  mode_run insufficient 17 "$mode"
  mode_run nontail 24 "$mode"
  mode_run floatbits 209 "$mode"
  mode_run fenv 2 "$mode"
done
# A typed raw Machine packet, bypassing the source parser, has a BRZ edge
# straight to the RET that also follows a potentially tail-lowered call.
# The RET must remain reachable for argc==1; the tail path must work for
# argc==2. The optimizer's temporary branch marks cannot stand in for a
# post-pruning CFG target map here.
as --64 -o "$T/raw.o" "$ROOT/tests/r209/raw_tail_target.S"
objcopy --dump-section .rodata="$T/raw-tail.raw" "$T/raw.o"
for mode in opt debug baseline combined; do
  opts=
  case "$mode" in
    debug) opts=--debug;;
    baseline) opts=--baseline;;
    combined) opts='--debug --baseline';;
  esac
  "$BIN" "$T/raw-tail.raw" "$T/raw-$mode.elf" $opts || fail "raw Machine control-flow packet $mode"
  n=$((n+1))
  set +e
  "$T/raw-$mode.elf" >"$T/raw.out"; got_one=$?
  "$T/raw-$mode.elf" extra >"$T/raw.out2"; got_two=$?
  set -e
  [ "$got_one" -eq 77 ] && [ "$got_two" -eq 209 ] || fail "raw branch-to-RET $mode: $got_one / $got_two"
  [ ! -s "$T/raw.out" ] && [ ! -s "$T/raw.out2" ] || fail 'raw emitted unexpected stdout'
  n=$((n+3))
done
# This would exhaust ordinary 8 MiB stacks many times over.
sed 's/rec(80,3,7)/rec(1000000,3,7)/' "$T/simple.kru" >"$T/deep.kru"
sed 's/rec(80,1,2/rec(1000000,1,2/' "$T/stack16.kru" >"$T/deep16.kru"
# 1,000,000*2+10 -> 130 mod 256; input accumulator wrapped in i32.
for mode in opt baseline; do
  mode_run deep 138 "$mode"
  mode_run deep16 120 "$mode"
done
# An extra 100,000 iterations through the independent GPR/XMM banks and
# two mixed spill slots, preserving the exact binary64 result (100002.0).
sed -e 's/80,one,one,two/100000,one,one,two/' -e 's/4635470653959438336/4681608498323128320/' "$T/mixed.kru" >"$T/deep_mixed.kru"
for mode in opt baseline; do
  mode_run deep_mixed 209 "$mode"
done
# Debug builds retain their actual call frames, optimized builds can tail-jump.
if ! command -v objdump >/dev/null 2>&1; then fail 'objdump required to verify guarded tail emission'; fi
for name in simple stack16 mixed cross_stack insufficient nontail; do
  objdump -D -b binary -mi386:x86-64 -Mintel --start-address=256 "$T/$name-opt.elf" >"$T/$name.dis"
done
objdump -D -b binary -mi386:x86-64 -Mintel --start-address=256 "$T/simple-debug.elf" >"$T/simple-debug.dis"
# Whole ELF binary is disassembled; restrict to direct near calls (E8),
# so header byte patterns cannot create coincidental mnemonics.
count_calls(){ grep -Ec '[[:space:]]call[[:space:]]+0x' "$1" || true; }
opt_calls=$(count_calls "$T/simple.dis")
dbg_calls=$(count_calls "$T/simple-debug.dis")
[ "$dbg_calls" -gt "$opt_calls" ] || fail 'debug call frames were not preserved'
n=$((n+1))
# Overflowing nonrecursive callee is *not* a tail jump if wrapper has no
# incoming stack space; the ordinary call must survive.
[ "$(count_calls "$T/insufficient.dis")" -gt "$(count_calls "$T/simple.dis")" ] || fail 'no-stack fallback missing'
n=$((n+1))
# An ordinary recursive call is not tail-position and must retain its call.
[ "$(count_calls "$T/nontail.dis")" -gt "$(count_calls "$T/simple.dis")" ] || fail 'nontail recursive call was incorrectly removed'
n=$((n+1))
if command -v readelf >/dev/null 2>&1; then
  readelf -SW "$T/simple-debug.elf" | grep -q '\.debug_frame' || fail 'debug unwind section missing'
  n=$((n+1))
fi
printf 'R209 native SysV tail calls, deep recursion, mixed ABI, fallbacks and debug: %s checks passed\n' "$n"
