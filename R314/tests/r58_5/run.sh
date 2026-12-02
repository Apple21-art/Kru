#!/usr/bin/env bash
# R58.5: widened native 511-record HIR/SSA/Machine pipeline.
# This regression intentionally invokes only the pinned first-party compiler.
set -euo pipefail
cd "$(dirname "$0")/../.."
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r585.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
mkdir -p "$work/blocked"
for cmd in cc gcc clang as ld nasm make python python3; do
  printf '#!/bin/sh\nexit 97\n' > "$work/blocked/$cmd"
  chmod +x "$work/blocked/$cmd"
done
export PATH="$work/blocked:$PATH"
status(){ local rc;set +e;"$@" >/dev/null 2>&1;rc=$?;set -e;printf '%s' "$rc"; }
check(){ local name=$1 expected=$2
  ./kru build "$work/$name.kru" "$work/$name.elf"
  [[ $(status "$work/$name.elf") == "$expected" ]] || { echo "$name incorrect exit" >&2;exit 1; }
  ./kru build "$work/$name.kru" "$work/$name.repeat.elf"
  cmp "$work/$name.elf" "$work/$name.repeat.elf" || { echo "$name nondeterministic" >&2;exit 1; }
}
# R58.4 stopped at 255 records. Twenty to thirty-two functions plus local
# declarations create 510 genuine HIR instructions and >255 Machine IR records.
: > "$work/wide.kru"
for ((i=1;i<32;i++));do
  printf 'fn f%d()->i32{' "$i" >> "$work/wide.kru"
  for ((j=0;j<6+(i<=5);j++));do printf 'let x%d:i32:=%d;' "$j" "$j" >> "$work/wide.kru";done
  printf 'ret %d}\n' "$i" >> "$work/wide.kru"
done
printf 'pub fn main()->i32{ret 42}\n' >> "$work/wide.kru"
check wide 42
./kru source-hir "$work/wide.kru" "$work/wide.khir"
./kru source-ssa "$work/wide.kru" "$work/wide.kssa"
./kru source-machine "$work/wide.kru" "$work/wide.kmach"
[[ $(head -c 8 "$work/wide.kssa") == KRSSA058 ]] || { echo 'missing versioned SSA magic' >&2;exit 1; }
[[ $(wc -c < "$work/wide.khir") == 4352 ]] || { echo 'unexpected wide HIR size' >&2;exit 1; }
# Directly exercise the representable 511-record boundary with one reachable
# CONST/RET and structurally valid unreachable instructions. Rebuilding SSA
# prunes the dead values but still validates the entire 511-record input.
b(){ local v;printf -v v '%03o' "$(( $1 & 255 ))";printf '%b' "\\$v"; }
w(){ b "$1";b "$(( $1 >> 8 ))"; }
d(){ w "$1";w "$(( $1 >> 16 ))"; }
rec(){ b "$1";b "$2";b "$3";b "$4";d "$5"; }
{ printf KRHIR037;d 1;d 511;w 0;w 511;d 0
  rec 1 0 0 0 42
  rec 6 0 0 0 0
  for ((i=0;i<508;i++));do rec 1 1 0 0 9;done
  rec 6 1 0 0 0
} > "$work/direct.khir"
./kru hir-ssa "$work/direct.khir" "$work/direct.kssa"
./kru ssa-machine "$work/direct.kssa" "$work/direct.kmach"
./kru machine-build "$work/direct.kmach" "$work/direct.elf"
[[ $(status "$work/direct.elf") == 42 ]] || { echo '511-record valid HIR failed' >&2;exit 1; }
# R161 composes 512 source records across separate bounded functions.
cp "$work/wide.elf" "$work/protected.elf"
sed 's/fn f6()->i32{/fn f6()->i32{let extra:i32:=1;/' "$work/wide.kru" > "$work/overflow.kru"
check overflow 42
# The 511-record limit now applies to each function independently. Repeated
# loop/break records reach it without exhausting the separate local vreg cap.
{
 printf 'pub fn main()->i32 {\n'
 for ((i=0;i<128;i++)); do printf 'loop { break }\n'; done
 printf 'ret 0\n}\n'
} > "$work/overflow.kru"
if ./kru build "$work/overflow.kru" "$work/protected.elf" >"$work/out" 2>"$work/err";then
 echo 'oversized single function unexpectedly accepted' >&2;exit 1
fi
grep -q '511 IR instructions per function' "$work/err"
cmp "$work/protected.elf" "$work/wide.elf" || { echo 'overflow clobbered existing output' >&2;exit 1; }
# The old SSA namespace must fail closed rather than being interpreted as v58.
cp "$work/wide.kssa" "$work/legacy.kssa"
printf KRSSA037 | dd of="$work/legacy.kssa" bs=1 seek=0 conv=notrunc 2>/dev/null
if ./kru ssa-machine "$work/legacy.kssa" "$work/protected.elf" >"$work/out" 2>"$work/err";then
 echo 'legacy SSA magic unexpectedly accepted' >&2;exit 1
fi
cmp "$work/protected.elf" "$work/wide.elf" || { echo 'legacy SSA changed output' >&2;exit 1; }
# Force SSA PHIs, call ABI types and conditional targets above old 255 limit.
: > "$work/flow.kru"
for ((i=1;i<20;i++));do
 printf 'fn g%d(a:i64,b:u32)->i64{ret a+cast<i64>(b)}\n' "$i" >> "$work/flow.kru"
done
printf 'pub fn main()->i32{' >> "$work/flow.kru"
for ((i=0;i<70;i++));do printf 'let x%d:i32:=%d;' "$i" "$i" >> "$work/flow.kru";done
cat >> "$work/flow.kru" <<'KRU'
var a:=38i64;var j:=0u32;
while j<4u32 { if j==2u32 {a+=1i64;} else {a+=1i64;} j+=1u32; }
if a==42i64 {ret 42}ret 1}
KRU
check flow 42
# Machine patch table capacity: 509 reachable jumps at 511 record count.
{ printf KRMACH31;d 1;d 511;w 0;w 511;d 0
  rec 1 0 0 0 42
  for ((i=1;i<510;i++));do rec 7 0 0 0 "$((i+1))";done
  rec 6 0 0 0 0
} > "$work/branch511.kmach"
./kru machine-build "$work/branch511.kmach" "$work/branch511.elf"
[[ $(status "$work/branch511.elf") == 42 ]] || { echo '511-record patch table failed' >&2;exit 1; }
# Late-function loops (at original node 482) exercise dominance and SSA
# synthetic entry accounting beyond 255.
: > "$work/late-loop.kru"
for ((i=1;i<31;i++));do
 printf 'fn f%d()->i32{' "$i" >> "$work/late-loop.kru"
 for ((j=0;j<6;j++));do printf 'let x%d:i32:=%d;' "$j" "$j" >> "$work/late-loop.kru";done
 printf 'ret %d}\n' "$i" >> "$work/late-loop.kru"
done
printf 'fn f31()->i32{var j:=0;while j<4{j+=1;}ret j}\npub fn main()->i32{ret f31()+38}\n' >> "$work/late-loop.kru"
check late-loop 42
echo 'R58.5 PASS: pinned native 510-record build, direct 511-record legacy HIR, 512-record source composition, local overflow rejection, PHIs, mixed types, versioned SSA, fail-atomic and late CFG, 509 patches, deterministic ELF (host tools blocked)'
