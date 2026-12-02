#!/usr/bin/env bash
# R58.11 named aggregate layout / tuple struct / unit struct verification.
set -euo pipefail
cd "$(dirname "$0")/../.."
w=$(mktemp -d "${TMPDIR:-/tmp}/kru-r5811.XXXXXXXX")
trap 'rm -rf -- "$w"' EXIT
mkdir "$w/blocked"
for t in cc gcc clang as ld nasm make python python3; do
  printf '#!/bin/sh\nexit 97\n' > "$w/blocked/$t"
  chmod +x "$w/blocked/$t"
done
export PATH="$w/blocked:$PATH"
positive=0;negative=0
ok() {
  local name=$1 source=$2 expected=${3:-42} got=0
  printf '%s\n' "$source" > "$w/program.kru"
  ./kru build "$w/program.kru" "$w/program.elf" >"$w/out" 2>"$w/err" || {
    echo "FAIL compile: $name" >&2; cat "$w/err" >&2;exit 1;
  }
  "$w/program.elf" >/dev/null 2>&1 || got=$?
  [[ $got -eq $expected ]] || { echo "FAIL $name: returned $got expected $expected" >&2;exit 1; }
  positive=$((positive+1))
}
no() {
  local name=$1 source=$2
  printf '%s\n' "$source" > "$w/program.kru"
  printf 'NEVER-OVERWRITE' > "$w/program.elf"
  if ./kru build "$w/program.kru" "$w/program.elf" >"$w/out" 2>"$w/err";then
    echo "FAIL accepted invalid declaration $name" >&2;exit 1
  fi
  [[ $(cat "$w/program.elf") == NEVER-OVERWRITE ]] || {
    echo "FAIL $name modified existing executable" >&2;exit 1;
  }
  negative=$((negative+1))
}
ok header 'struct Header { magic: u32, version: u16, flags: u16 } pub fn main()->i32{ret cast<i32>(comptime {size_of<Header>()})+34}'
ok header-align 'struct Header { magic: u32, version: u16, flags: u16 } pub fn main()->i32{ret cast<i32>(comptime {align_of<Header>()})+38}'
ok padded 'struct P { a: u8, b: u64 } pub fn main()->i32{ret cast<i32>(comptime{size_of<P>()})+26}'
ok padded-align 'struct P { a: u8, b: u64 } pub fn main()->i32{ret cast<i32>(comptime{align_of<P>()})+34}'
ok packed-by-fields 'struct P {a:u8,b:u16,c:u8} pub fn main()->i32{ret cast<i32>(comptime{size_of<P>()})+36}'
ok nested 'struct Header{a:u32,b:u16,c:u16} struct Packet{tag:u8,data:[Header;4]} pub fn main()->i32{ret cast<i32>(comptime{size_of<Packet>()+align_of<Packet>()})+2}'
ok array 'struct H {a:u16,b:u16} pub fn main()->i32{ret cast<i32>(comptime{size_of<[H;10]>()})+2}'
ok tuple 'struct Color(u8,u16,u32) pub fn main()->i32{ret cast<i32>(comptime{size_of<Color>()+align_of<Color>()})+30}'
ok tuple-empty 'struct Nothing() pub fn main()->i32{ret cast<i32>(comptime{size_of<Nothing>()})+42}'
ok unit 'struct Unit pub fn main()->i32{ret cast<i32>(comptime{align_of<Unit>()})+41}'
ok zero-array 'struct Unit pub fn main()->i32{ret cast<i32>(comptime{size_of<[Unit;100]>()})+42}'
ok pub-decl 'pub struct Flags{a:u8} pub fn main()->i32{ret cast<i32>(comptime{size_of<Flags>()})+41}'
ok two-functions 'struct P{a:u32} fn work()->i32{ret cast<i32>(comptime{size_of<P>()})+38} pub fn main()->i32{ret work()}'
ok anonymous-previous-functions 'fn work()->i32 {ret 41} struct Empty pub fn main()->i32 {ret work()+cast<i32>(comptime{align_of<Empty>()})}'
ok known-vector 'struct H{a:u8,b:u64} pub fn main()->i32{ret cast<i32>(comptime{size_of<[[H; 1+1];1]>()})+10}'
no duplicate-struct 'struct H{a:u8} struct H{b:u32} pub fn main()->i32{ret 42}'
no duplicate-field 'struct H{a:u8,a:u32} pub fn main()->i32{ret 42}'
no unknown-field-type 'struct H{a:Other} pub fn main()->i32{ret 42}'
no forward-layout 'struct A{b:B} struct B{a:u32} pub fn main()->i32{ret 42}'
no by-value-recursion 'struct SelfType { next: SelfType } pub fn main()->i32{ret 42}'
no unknown-size 'struct S{x:str} pub fn main()->i32{ret 42}'
no nonconstant-array 'struct S{x:[u8;foo]} pub fn main()->i32{ret 42}'
no bad-array-div 'struct S{x:[u8;4/0]} pub fn main()->i32{ret 42}'
no size-overflow 'struct S{x:[u8;18446744073709551615],y:u64} pub fn main()->i32{ret 42}'
no size-overflow-2 'struct S{x:[u64;2305843009213693951],y:u64} pub fn main()->i32{ret 42}'
no bad-tuple 'struct Bad(u8,Unknown) pub fn main()->i32{ret 42}'
no builtin-shadow 'struct u32{a:u8} pub fn main()->i32{ret 42}'
no type-as-runtime-value 'struct H{a:u8} pub fn main()->i32{let h: H := 0;ret 42}'
# Dedicated bounds for structs (64) and field declarations (64).
structs=''
for ((i=0;i<64;i++));do structs+="struct S$i { value: u8 } ";done
ok 64-structs "$structs pub fn main()->i32{ret cast<i32>(comptime{size_of<S63>()})+41}"
no 65-structs "$structs struct Overflow{value:u8} pub fn main()->i32{ret 42}"
fields='';for ((i=0;i<64;i++));do fields+="f$i: u8, ";done
ok 64-fields "struct S{$fields} pub fn main()->i32{ret cast<i32>(comptime{size_of<S>()})-22}"
no 65-fields "struct S{$fields overflow:u8} pub fn main()->i32{ret 42}"
# Repeat byte-identical compilation with pinned native source stage.
printf 'struct H{a:u8,b:u64} pub fn main()->i32{ret cast<i32>(comptime{size_of<H>()})+26}\n' > "$w/program.kru"
./kru build "$w/program.kru" "$w/one.elf"
./kru build "$w/program.kru" "$w/two.elf"
cmp "$w/one.elf" "$w/two.elf"
./kru typed-hir "$w/program.kru" "$w/one.khir"
./kru typed-hir "$w/program.kru" "$w/two.khir"
cmp "$w/one.khir" "$w/two.khir"
echo "R58.11 PASS: $positive executable layout checks; $negative rejection checks; deterministic output; host development tools blocked"
