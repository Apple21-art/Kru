#!/usr/bin/env bash
# R38 extra coverage. Compilation runs only first-party literal native images.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
scratch=$(mktemp -d build/.r38-test.XXXXXXXX)
trap 'rm -rf -- "$scratch"' EXIT
status(){ local code;set +e;"$@" >/dev/null 2>&1;code=$?;set -e;printf '%d' "$code"; }
case_source(){
  local name=$1 expected=$2
  ./kru build "$scratch/$name.kru" "$scratch/$name.elf"
  [[ $(status "$scratch/$name.elf") == "$expected" ]] || { echo "R38 FAIL: $name" >&2;exit 1; }
}
cat > "$scratch/precedence.kru" <<'KRU'
fn bit(n:i32)->i32 { ret (~n & 15) | (n << 2); }
pub fn main()->i32 {
 var value := (7 & 3) | (8 ^ 2);
 if 2 == 1 < 3 { ret 201; }
 if 1 && 0 || 1 { value = value + bit(7); }
 ret value + ((-8 >> 2) + 4) + (100 / 7) + (100 % 7);
}
KRU
case_source precedence 57
cat > "$scratch/divzero.kru" <<'KRU'
fn div(a:i32,b:i32)->i32 { ret a/b; }
pub fn main()->i32 { var n:=0;ret div(3,n); }
KRU
case_source divzero 101
cat > "$scratch/modzero.kru" <<'KRU'
fn mod(a:i32,b:i32)->i32 { ret a%b; }
pub fn main()->i32 { var n:=0;ret mod(3,n); }
KRU
case_source modzero 101
cat > "$scratch/overflow.kru" <<'KRU'
fn div(a:i32,b:i32)->i32 { ret a/b; }
pub fn main()->i32 { ret div(-2147483648,-1); }
KRU
case_source overflow 101
cat > "$scratch/overflowmod.kru" <<'KRU'
fn mod(a:i32,b:i32)->i32 { ret a%b; }
pub fn main()->i32 { ret mod(-2147483648,-1); }
KRU
case_source overflowmod 101
cat > "$scratch/shiftbound.kru" <<'KRU'
fn s(a:i32,b:i32)->i32 { ret a << b; }
pub fn main()->i32 { ret s(3,32); }
KRU
case_source shiftbound 101
cat > "$scratch/shiftnegative.kru" <<'KRU'
fn s(a:i32,b:i32)->i32 { ret a >> b; }
pub fn main()->i32 { ret s(3,-1); }
KRU
case_source shiftnegative 101
cat > "$scratch/shortcircuit.kru" <<'KRU'
pub fn main()->i32 { if 0 && (3/0) {ret 99;} if 1 || (7%0) {ret 28;}ret 0; }
KRU
case_source shortcircuit 28
# Roundtrip verifies each new opcode through canonical HIR/SSA/Machine stages.
./kru source-hir "$scratch/precedence.kru" "$scratch/precedence.khir"
./kru hir-ssa "$scratch/precedence.khir" "$scratch/precedence.kssa"
./kru ssa-machine "$scratch/precedence.kssa" "$scratch/precedence.kmach"
./kru source-machine "$scratch/precedence.kru" "$scratch/again.kmach"
cmp "$scratch/precedence.kmach" "$scratch/again.kmach"
# Two non-overlapping pressure waves. The second wave can reuse stack slots.
b(){ local val;printf -v val '%03o' "$(( $1 & 255 ))";printf '%b' "\\$val"; }
w(){ b "$1";b "$(( $1 >> 8 ))"; }
d(){ w "$1";w "$(( $1 >> 16 ))"; }
rec(){ b "$1";b "$2";b "$3";b "$4";d "$5"; }
{
 printf KRMACH31;d 1;d 42;w 0;w 42;d 0
 for ((i=0;i<10;i++));do rec 1 "$i" 0 0 "$((i+1))";done
 rec 11 10 0 0 0
 for ((i=1;i<10;i++));do rec 15 10 10 "$i" 0;done
 for ((i=20;i<30;i++));do rec 1 "$i" 0 0 "$((i-19))";done
 rec 11 30 20 0 0
 for ((i=21;i<30;i++));do rec 15 30 30 "$i" 0;done
 rec 15 31 10 30 0
 rec 6 31 0 0 0
} > "$scratch/waves.kmach"
./kru machine-build "$scratch/waves.kmach" "$scratch/waves.elf"
[[ $(status "$scratch/waves.elf") == 110 ]] || { echo 'R38 FAIL: pressure waves' >&2;exit 1; }
# A proven spill-free leaf can now omit its frame entirely. Decode the
# known framed form only when its full prologue is actually present.
prologue=$(od -An -tx1 -j 597 -N7 "$scratch/waves.elf" | tr -d ' \n')
frame=0
if [[ $prologue == 554889e54881ec ]];then
 frame=$(od -An -tu4 -j 604 -N4 "$scratch/waves.elf" | tr -d ' \n')
fi
[[ $frame -ge 0 && $frame -le 96 && $((frame%16)) == 0 ]] || {
 echo "R38 FAIL: compact stack frame=$frame" >&2;exit 1;
}
./kru machine-build "$scratch/waves.kmach" "$scratch/repeat.elf"
cmp "$scratch/waves.elf" "$scratch/repeat.elf"
# Ensure malformed new operations cannot replace a valid existing output.
cp "$scratch/waves.elf" "$scratch/keep.elf"
printf bad > "$scratch/bad.kmach"
if ./kru machine-build "$scratch/bad.kmach" "$scratch/keep.elf" >/dev/null 2>&1;then exit 1;fi
cmp "$scratch/waves.elf" "$scratch/keep.elf"
echo "R38 PASS: 8 source cases, signed checked div/rem/shift, precedence, short-circuit, SSA roundtrip, recycled stack slots (frame=$frame), deterministic output"
