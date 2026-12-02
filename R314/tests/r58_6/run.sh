#!/usr/bin/env bash
# R58.6: type-bearing native HIR / SSA gate, canonical revalidation, negative tests.
set -euo pipefail
cd "$(dirname "$0")/../.."
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r586.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
mkdir "$work/blocked"
for cmd in cc gcc clang as ld nasm make python python3;do
  printf '#!/bin/sh\nexit 97\n' > "$work/blocked/$cmd"
  chmod 755 "$work/blocked/$cmd"
done
export PATH="$work/blocked:$PATH"
status(){ local rc;set +e;"$@" >/dev/null 2>&1;rc=$?;set -e;printf '%s' "$rc"; }
positive=0
run(){ local name=$1 expected=$2 source=$3
  printf '%s\n' "$source" > "$work/source.kru"
  ./kru build "$work/source.kru" "$work/$name.elf"
  [[ $(status "$work/$name.elf") == "$expected" ]] || { echo "wrong execution $name" >&2;exit 1; }
  ./kru build "$work/source.kru" "$work/$name.repeat.elf"
  cmp "$work/$name.elf" "$work/$name.repeat.elf"
  ((positive+=1))
}
run i32 42 'pub fn main()->i32{ret 42}'
run u32 42 'pub fn main()->i32{let x:=4294967295u32;if x+1u32==0u32{ret 42}ret 1}'
run mixed 42 'fn f(a:i64,b:u32)->i64{ret a+cast<i64>(b)}pub fn main()->i32{let x:=f(5000000000i64,42u32);ret cast<i32>(x-5000000000i64)}'
run sign-extension 42 'pub fn main()->i32{let x:i32:=-1;let y:i64:=cast<i64>(x);ret cast<i32>(y)+43}'
run checked-cast-trap 101 'pub fn main()->i32{let x:=2147483648i64;ret cast<i32>(x)}'
run loop 42 'pub fn main()->i32{var x:=0u32;while x<42u32{x+=1u32}ret cast<i32>(x)}'
printf '%s\n' 'fn f(a:i32,b:i64)->i64{ret cast<i64>(a)+b}pub fn main()->i32{ret cast<i32>(f(40,2i64))}' > "$work/source.kru"
./kru typed-hir "$work/source.kru" "$work/typed.khir"
./kru typed-ssa "$work/source.kru" "$work/typed.kssa"
./kru typed-machine "$work/source.kru" "$work/typed.kmach"
./kru source-hir "$work/source.kru" "$work/old.khir"
./kru source-ssa "$work/source.kru" "$work/old.kssa"
./kru source-machine "$work/source.kru" "$work/old.kmach"
[[ $(head -c 8 "$work/typed.khir") == KRHIR059 ]]
[[ $(head -c 8 "$work/typed.kssa") == KRSSA059 ]]
[[ $(head -c 8 "$work/old.khir") == KRHIR037 ]]
[[ $(head -c 8 "$work/old.kssa") == KRSSA058 ]]
[[ $(head -c 8 "$work/typed.kmach") == KRMACH60 ]]
[[ $(head -c 8 "$work/old.kmach") == KRMACH31 ]]
# R58.7 retains the identical instruction core with a typed machine witness.
head -c "$(wc -c < "$work/old.kmach")" "$work/typed.kmach" > "$work/typed-core.kmach"
printf KRMACH31 | dd of="$work/typed-core.kmach" bs=1 seek=0 conv=notrunc status=none
cmp "$work/typed-core.kmach" "$work/old.kmach"
./kru hir-ssa "$work/typed.khir" "$work/recreated.kssa"
cmp "$work/typed.kssa" "$work/recreated.kssa"
./kru ssa-machine "$work/typed.kssa" "$work/recreated.kmach"
cmp "$work/typed.kmach" "$work/recreated.kmach"
./kru machine-build "$work/typed.kmach" "$work/typed.elf"
[[ $(status "$work/typed.elf") == 42 ]]
# Compact sidecar is 16 + F * (1 return type + 256 vreg IDs).
[[ $(( $(wc -c < "$work/typed.khir") - $(wc -c < "$work/old.khir") )) == $((16+2*257)) ]]
# Existing outputs may not be modified by a malformed typed HIR/SSA.
printf PRESERVE > "$work/protected"
reject(){ local input=$1 from=$2
 if [[ $from == hir ]];then
   if ./kru hir-ssa "$input" "$work/protected" >"$work/out" 2>"$work/err";then echo "invalid HIR accepted" >&2;exit 1;fi
 else
   if ./kru ssa-machine "$input" "$work/protected" >"$work/out" 2>"$work/err";then echo "invalid SSA accepted" >&2;exit 1;fi
 fi
 [[ $(cat "$work/protected") == PRESERVE ]] || { echo "failed compilation overwrote output" >&2;exit 1; }
}
cp "$work/typed.khir" "$work/bad-magic.khir"
printf 'BADTYP59' | dd of="$work/bad-magic.khir" bs=1 seek="$(( $(wc -c < "$work/old.khir") ))" conv=notrunc status=none
reject "$work/bad-magic.khir" hir
cp "$work/typed.khir" "$work/bad-return.khir"
# The return type table begins at core HIR size + 16.
core=$(wc -c < "$work/old.khir")
printf '\004' | dd of="$work/bad-return.khir" bs=1 seek="$((core+16))" conv=notrunc status=none
reject "$work/bad-return.khir" hir
cp "$work/typed.khir" "$work/bad-register.khir"
# First register in main's 256-byte type table is at core + 16 + nf.
# Make its type invalid and ensure the independent verifier fails closed.
printf '\377' | dd of="$work/bad-register.khir" bs=1 seek="$((core+16+2))" conv=notrunc status=none
reject "$work/bad-register.khir" hir
cp "$work/typed.kssa" "$work/bad-ssa.kssa"
printf 'KRSSA058' | dd of="$work/bad-ssa.kssa" bs=1 count=8 seek=0 conv=notrunc status=none
reject "$work/bad-ssa.kssa" ssa
# The extra SSA value-ID type table is part of the canonical signed wire.
# Changing a single return/parameter/PHI provenance byte is rejected.
cp "$work/typed.kssa" "$work/bad-value.kssa"
suffix=$(LC_ALL=C grep -abo 'KRTYP059' "$work/bad-value.kssa" | tail -1 | cut -d: -f1)
[[ -n $suffix ]]
printf '\004' | dd of="$work/bad-value.kssa" bs=1 seek="$((suffix+24))" conv=notrunc status=none
reject "$work/bad-value.kssa" ssa
# A full 32-function source must still run under the typed path.
: > "$work/large.kru"
for ((i=1;i<32;i++));do
  printf 'fn f%d()->i32{ret %d}\n' "$i" "$i" >> "$work/large.kru"
done
printf 'pub fn main()->i32{ret f31()+11}\n' >> "$work/large.kru"
./kru build "$work/large.kru" "$work/large.elf"
[[ $(status "$work/large.elf") == 42 ]]
./kru typed-hir "$work/large.kru" "$work/large.khir"
./kru source-hir "$work/large.kru" "$work/large-old.khir"
[[ $(( $(wc -c < "$work/large.khir") - $(wc -c < "$work/large-old.khir") )) == $((16+32*257)) ]]
echo "R58.6 PASS: $positive normal native executions including checked trap; canonical typed HIR/SSA, mixed signatures, compact 1/2/32-function sidecars, 5 corrupt-wire rejections, fail-atomic output, deterministic ELF; host toolchain/Python blocked"
