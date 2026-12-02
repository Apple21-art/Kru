#!/usr/bin/env bash
# Kru R58.12: first-party native field offsets and typed top-level constants.
set -euo pipefail
cd "$(dirname "$0")/../.."
w=$(mktemp -d "${TMPDIR:-/tmp}/kru-r5812.XXXXXXXX")
trap 'rm -rf -- "$w"' EXIT
mkdir "$w/blocked"
for t in cc gcc clang as ld nasm make python python3; do
  printf '#!/bin/sh\nexit 97\n' >"$w/blocked/$t"
  chmod +x "$w/blocked/$t"
done
export PATH="$w/blocked:$PATH"
positive=0;negative=0
ok() {
  local name=$1 source=$2 expected=${3:-42} got=0
  printf '%s\n' "$source" >"$w/in.kru"
  ./kru build "$w/in.kru" "$w/out.elf" >"$w/stdout" 2>"$w/stderr" || {
    printf 'FAIL compile %s\n' "$name" >&2;cat "$w/stderr" >&2;exit 1;
  }
  "$w/out.elf" >/dev/null 2>&1 || got=$?
  [[ $got == "$expected" ]] || { printf 'FAIL %s: %d != %d\n' "$name" "$got" "$expected" >&2;exit 1; }
  positive=$((positive+1))
}
no() {
  local name=$1 source=$2
  printf '%s\n' "$source" >"$w/in.kru"
  printf 'SAFE-OUTPUT' >"$w/out.elf"
  if ./kru build "$w/in.kru" "$w/out.elf" >"$w/stdout" 2>"$w/stderr"; then
    printf 'FAIL invalid input accepted: %s\n' "$name" >&2;exit 1
  fi
  [[ $(cat "$w/out.elf") == 'SAFE-OUTPUT' ]] || { printf 'FAIL output overwritten: %s\n' "$name" >&2;exit 1; }
  negative=$((negative+1))
}
ok first-field 'struct S { a:u8,b:u64 } pub fn main()->i32{ret cast<i32>(comptime{offset_of<S>(a)})+42}'
ok padded-field 'struct S { a:u8,b:u64 } pub fn main()->i32{ret cast<i32>(comptime{offset_of<S>(b)})+34}'
ok nested-header 'struct H{a:u32,b:u16,c:u16} struct P{tag:u8,h:[H;4]} pub fn main()->i32{ret cast<i32>(comptime{offset_of<P>(h)+offset_of<H>(c)})+32}'
ok tuple-index 'struct C(u8,u16,u32) pub fn main()->i32{ret cast<i32>(comptime{offset_of<C>(2)})+38}'
ok tuple-zero 'struct C(u64,u8) pub fn main()->i32{ret cast<i32>(comptime{offset_of<C>(0)})+42}'
ok index-named 'struct H { a:u8,b:u64 } pub fn main()->i32{ret cast<i32>(comptime{offset_of<H>(1)})+34}'
ok zero-unit 'struct Empty pub fn main()->i32{ret cast<i32>(comptime{size_of<Empty>()})+42}'
ok size-and-offset 'struct H { a:u8,b:u64,c:u16 } pub fn main()->i32{ret cast<i32>(comptime{size_of<H>()+offset_of<H>(c)})+2}'
ok deep-align 'struct A{x:[u8;3],y:[[u32;2];2],z:u16} pub fn main()->i32{ret cast<i32>(comptime{offset_of<A>(z)})+22}'
ok constant-int 'const X:i32 := comptime{40+2} pub fn main()->i32{ret X}'
ok constant-u32 'const X:u32 := comptime{40+2}; fn f(x:u32)->u32{ret x} pub fn main()->i32{ret cast<i32>(f(X))}'
ok constant-i64 'const X:i64 := comptime{5000000000} pub fn main()->i32{ret cast<i32>(X-4999999958i64)}'
ok constant-u64-max 'const M:u64 := comptime{0xFFFF_FFFF_FFFF_FFFF} pub fn main()->i32{if M==0xFFFF_FFFF_FFFF_FFFFu64{ret 42} ret 1}'
ok chained 'const A:u64 := comptime{5} const B:u64 := comptime{A*8+2} pub fn main()->i32{ret cast<i32>(B)}'
ok from-layout 'struct H{tag:u8,value:u64,c:u16} const POS:u64 := comptime{offset_of<H>(c)} const BYTE_COUNT:u64 := comptime{size_of<H>()} pub fn main()->i32{ret cast<i32>(POS+BYTE_COUNT)+2}'
ok from-arrays 'const LEN:u64 := comptime{7} struct B{buffer:[u16;LEN],tail:u32} pub fn main()->i32{ret cast<i32>(comptime{size_of<B>()+offset_of<B>(tail)})+6}'
ok globals-in-calls 'struct H{a:u8,b:u64} const POS:u32 := comptime{offset_of<H>(b)} fn f(x:u32)->u32{ret x+POS} pub fn main()->i32{ret cast<i32>(f(34u32))}'
ok locals-shadow 'const X:i32 := comptime{99} pub fn main()->i32{let X := 42; ret X}'
ok pub-const 'pub const X:i32 := comptime{42} pub fn main()->i32{ret X}'
ok shift-const 'const X:u32 := comptime{(1<<5)+10} pub fn main()->i32{ret cast<i32>(X)}'
ok multi-function 'struct H{a:u32,b:u16} const O:i64 := comptime{offset_of<H>(b)} fn a(x:i64)->i64{ret x+O} pub fn main()->i32{ret cast<i32>(a(38i64))}'
no unknown-field 'struct H{a:u8} pub fn main()->i32{ret cast<i32>(comptime{offset_of<H>(b)})}'
no unknown-type 'pub fn main()->i32{ret cast<i32>(comptime{offset_of<H>(a)})}'
no tuple-overflow 'struct H(u8,u64) pub fn main()->i32{ret cast<i32>(comptime{offset_of<H>(2)})}'
no unit-overflow 'struct H pub fn main()->i32{ret cast<i32>(comptime{offset_of<H>(0)})}'
no invalid-tuple-name 'struct H(u8,u64) pub fn main()->i32{ret cast<i32>(comptime{offset_of<H>(foo)})}'
no invalid-offset-syntax 'struct H{a:u8} pub fn main()->i32{ret cast<i32>(comptime{offset_of<H>(a})}'
no nonconstant-offset 'struct H{a:u8} pub fn main()->i32{let x:=0 ret cast<i32>(comptime{offset_of<H>(x)})}'
no duplicate-const 'const A:i32:=comptime{1} const A:i32:=comptime{2} pub fn main()->i32{ret A}'
no bad-type 'const A:f64:=comptime{42} pub fn main()->i32{ret 42}'
no int32-overflow 'const A:i32:=comptime{2147483648} pub fn main()->i32{ret 42}'
no uint32-overflow 'const A:u32:=comptime{4294967296} pub fn main()->i32{ret 42}'
no int64-overflow 'const A:i64:=comptime{9223372036854775808} pub fn main()->i32{ret 42}'
no unsigned-overflow 'const A:u64:=comptime{18446744073709551616} pub fn main()->i32{ret 42}'
no negative-comptime 'const A:u64:=comptime{0-1} pub fn main()->i32{ret 42}'
no div-zero-comptime 'const A:u32:=comptime{3/0} pub fn main()->i32{ret 42}'
no forward-constant 'const A:u64:=comptime{B} const B:u64:=comptime{42} pub fn main()->i32{ret cast<i32>(A)}'
no implicit-type-mismatch 'const A:u64:=comptime{42} pub fn main()->i32{ret A}'
no runtime-constant-mutation 'const A:i32:=comptime{42} pub fn main()->i32{A=1;ret 42}'
no mixed-typed-add 'const A:u32:=comptime{42} pub fn main()->i32{ret A+1i32}'
# Metadata capacity and correct storage beyond one 16-entry scratch table.
fields="";for ((i=0;i<64;i++));do fields+="f$i:u8,";done
ok sixtyfour-fields "struct Many{$fields} pub fn main()->i32{ret cast<i32>(comptime{offset_of<Many>(f63)})-21}"
consts="";for ((i=0;i<64;i++));do consts+="const C$i:u32:=comptime{$i} ";done
ok sixtyfour-constants "$consts pub fn main()->i32{ret cast<i32>(C42)}"
no sixtyfive-constants "$consts const Extra:u32:=comptime{42} pub fn main()->i32{ret 42}"
# Non-tampering semantics: a pure constant and its literal generate identical typed HIR.
printf 'const C:i32:=comptime{42} pub fn main()->i32{ret C}\n' >"$w/a.kru"
printf 'pub fn main()->i32{ret 42}\n' >"$w/b.kru"
./kru typed-hir "$w/a.kru" "$w/a.hir"
./kru typed-hir "$w/b.kru" "$w/b.hir"
cmp "$w/a.hir" "$w/b.hir"
# Prove stable typed-HIR and final machine code.
printf 'struct H{a:u8,b:u64} const P:u64:=comptime{offset_of<H>(b)} pub fn main()->i32{ret cast<i32>(P)+34}\n' >"$w/in.kru"
./kru build "$w/in.kru" "$w/one.elf"
./kru build "$w/in.kru" "$w/two.elf"
cmp "$w/one.elf" "$w/two.elf"
./kru typed-hir "$w/in.kru" "$w/one.khir"
./kru typed-hir "$w/in.kru" "$w/two.khir"
cmp "$w/one.khir" "$w/two.khir"
echo "R58.12 PASS: $positive native execution cases, $negative rejected invalid cases, reproducible ELF + typed HIR; production host tools blocked"
