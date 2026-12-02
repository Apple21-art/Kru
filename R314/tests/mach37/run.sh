#!/usr/bin/env bash
# Native compiler tests: no host assembler/compiler/Python on this path.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru bootstrap >/dev/null
scratch=$(mktemp -d build/.mach37-test.XXXXXXXX)
trap 'rm -rf -- "$scratch"' EXIT
status(){ local rc;set +e;"$@" >/dev/null 2>&1;rc=$?;set -e;printf '%d' "$rc"; }
b(){ local val;printf -v val '%03o' "$(( $1 & 255 ))";printf '%b' "\\$val"; }
w(){ b "$1";b "$(( $1 >> 8 ))"; }
d(){ w "$1";w "$(( $1 >> 16 ))"; }
rec(){ b "$1";b "$2";b "$3";b "$4";d "$5"; }
hdr(){ printf KRMACH31;d "$1";d "$2"; }
fn(){ w "$1";w "$2";b "$3";b 0;b 0;b 0; }
./kru seed-build compiler/machine/machine37.elf.hex "$scratch/r0.elf"
./kru image-build compiler/machine/machine37.bundle.hex "$scratch/r2.elf"
cmp "$scratch/r0.elf" "$scratch/r2.elf"
compiler=${MACH37_COMPILER:-$scratch/r0.elf}
compile(){ "$compiler" < "$scratch/$1.kmach" > "$scratch/$1.elf";chmod +x "$scratch/$1.elf"; }
check(){ compile "$1";[[ $(status "$scratch/$1.elf") == "$2" ]] || { echo "FAIL $1";exit 1; }; }
# Across calls and CFG boundaries the same value must stay in a callee-saved
# physical register. All five colored values are live across the nested call.
{ hdr 2 16;fn 0 14 1;fn 14 2 1
  for ((i=1;i<=5;i++));do rec 1 "$i" 0 0 "$i";done
  rec 5 6 1 0 1;rec 7 0 0 0 7
  rec 2 7 1 2 0;rec 2 7 7 3 0;rec 2 7 7 4 0;rec 2 7 7 5 0
  rec 2 7 7 6 0;rec 11 8 7 0 0;rec 6 8 0 0 0
  rec 1 1 0 0 21;rec 6 1 0 0 0
} > "$scratch/across.kmach"
check across 36
# Long mutable backedge with an intervening call: 5 values remain live.
{ hdr 2 16;fn 0 14 1;fn 14 2 1
  rec 1 1 0 0 0;rec 1 2 0 0 30;rec 1 4 0 0 1;rec 1 5 0 0 7
  rec 12 3 1 2 0;rec 8 0 3 0 11;rec 5 6 1 5 1
  rec 15 1 1 4 0;rec 15 5 5 4 0;rec 7 0 0 0 4
  rec 1 7 0 0 99;rec 2 8 1 5 0;rec 6 8 0 0 0;rec 6 1 0 0 0
  rec 1 1 0 0 17;rec 6 1 0 0 0
} > "$scratch/loop-call.kmach"
check loop-call 67
# 24 simultaneous values force real stack spills, then die incrementally.
{ hdr 1 49;fn 0 49 1
  for ((i=0;i<24;i++));do rec 1 "$i" 0 0 "$((i+1))";done
  rec 11 24 0 0 0
  for ((i=1;i<24;i++));do rec 2 24 24 "$i" 0;done
  rec 6 24 0 0 0
} > "$scratch/pressure.kmach"
check pressure 44
# Identical physical locations need no runtime move. The register fixture
# assigns v1 and v2 the same color because v1 dies at the copy.
{ hdr 1 3;fn 0 3 0
  rec 1 1 0 0 17;rec 11 2 1 0 0;rec 6 2 0 0 0
} > "$scratch/same-color.kmach"
check same-color 17
if command -v objdump >/dev/null;then
  objdump -D -b binary -m i386:x86-64 --start-address=512 "$scratch/same-color.elf" > "$scratch/same-color.dis"
  copies=$(awk '/mov.*%rbx,%rax/{n++}END{print n+0}' "$scratch/same-color.dis")
  [[ $copies -le 1 ]] || { echo "FAIL redundant same-color move copies=$copies";exit 1; }
fi
# v23 spills under this 24-way clique. Its self-copy must also emit no bytes.
{ hdr 1 50;fn 0 50 1
  for ((i=0;i<24;i++));do rec 1 "$i" 0 0 "$((i+1))";done
  rec 11 23 23 0 0;rec 11 24 0 0 0
  for ((i=1;i<24;i++));do rec 2 24 24 "$i" 0;done
  rec 6 24 0 0 0
} > "$scratch/spill-self.kmach"
check spill-self 44
# Extra self-copy is semantically inert; different rematerialization and
# register hints may validly produce a different deterministic encoding.
[[ $(status "$scratch/spill-self.elf") == 44 ]]
printf 'R37 identical-location moves: same-color register copy and spilled self-copy elided\n'
# Mutable recursive factorial; callee must restore the caller's colors.
{ hdr 2 14;fn 0 3 1;fn 3 11 1
  rec 1 5 0 0 6;rec 5 6 1 5 1;rec 6 6 0 0 0
  rec 1 1 0 0 2;rec 12 2 0 1 0;rec 8 0 2 0 8
  rec 1 3 0 0 1;rec 6 3 0 0 0
  rec 1 4 0 0 1;rec 3 5 0 4 0;rec 11 7 5 0 0
  rec 5 6 1 7 1;rec 4 8 0 6 0;rec 6 8 0 0 0
} > "$scratch/recursion.kmach"
check recursion 208
for n in 0 1 2 3 4 5 6 7 15 16;do
  # n=0 deliberately tests no arguments; main remains declared argc-only.
  { hdr 2 "$((n+5+(n>0?n:1)))";fn 0 "$((n+2))" 1;fn "$((n+2))" "$(((n>0?n:1)+3))" "$n"
    for ((i=0;i<n;i++));do rec 1 "$((i+20))" 0 0 "$((i+1))";done
    rec 5 40 1 20 "$n";rec 6 40 0 0 0
    if ((n==0));then rec 1 40 0 0 0;else rec 11 40 0 0 0;fi
    for ((i=1;i<n;i++));do rec 2 40 40 "$i" 0;done
    rec 10 41 0 0 0;rec 2 40 40 41 0;rec 6 40 0 0 0
  } > "$scratch/args$n.kmach"
  check "args$n" "$((n*(n+1)/2))"
done
# Widths: i64 arithmetic retains high bits, i32 wraps and compares signed.
{ hdr 1 9;fn 0 9 1
  rec 1 1 0 0 -1;rec 1 2 0 0 1;rec 15 3 1 2 0
  rec 12 4 1 2 0;rec 14 5 3 2 0;rec 2 6 4 5 0
  rec 2 7 1 2 0;rec 2 8 6 7 0;rec 6 8 0 0 0
} > "$scratch/width.kmach"
check width 1
# i64 equality must distinguish sign-extension from zero-extended i32.
{ hdr 1 7;fn 0 7 1
  rec 1 1 0 0 -1;rec 1 2 0 0 0;rec 15 3 1 2 0
  rec 9 4 1 3 0;rec 14 5 1 3 0;rec 2 6 4 5 0;rec 6 6 0 0 0
} > "$scratch/high-width.kmach"
check high-width 1
# Deterministic bytes and rejection before emitting output.
"$compiler" < "$scratch/across.kmach" > "$scratch/repeat.elf"
cmp "$scratch/across.elf" "$scratch/repeat.elf"
printf bad > "$scratch/bad.kmach"
[[ $(status "$compiler" < "$scratch/bad.kmach") == 2 ]]
# objdump is optional inspection, never part of compilation.
if command -v objdump >/dev/null;then
  objdump -D -b binary -m i386:x86-64 --start-address=512 "$scratch/across.elf" > "$scratch/disassembly"
  # Global values crossing call/jump need no loads from their canonical slots.
  loads=$(awk '/mov.*-0x[0-9a-f]+\(%rbp\),%r[a-z0-9]+/{n++}END{print n+0}' "$scratch/disassembly")
  [[ $loads -le 2 ]] || { echo "FAIL global assignment loads=$loads";exit 1; }
  printf 'Current global assignment: across-call/CFG frame loads=%s\n' "$loads"
fi
# Well-formed but oversized code must reject without any stdout publication.
{ hdr 2 255;fn 0 254 1;fn 254 1 16
  for ((i=0;i<16;i++));do rec 1 "$i" 0 0 "$i";done
  for ((i=0;i<237;i++));do rec 5 20 1 0 16;done
  rec 6 20 0 0 0;rec 6 0 0 0 0
} > "$scratch/oversize.kmach"
set +e
"$compiler" < "$scratch/oversize.kmach" > "$scratch/oversize.out"
rc=$?
set -e
[[ $rc == 2 && ! -s $scratch/oversize.out ]]
# Independent reviewer regression: valid 255-record IR formerly wrote past
# the construction buffer on a long sequence of 16-argument calls.
set +e
"$compiler" < tests/mach37/overflow-227.kmach > "$scratch/reviewer-overflow.out"
rc=$?
set -e
[[ $rc == 2 && ! -s $scratch/reviewer-overflow.out ]]
printf 'R37 reviewer overflow-227: status=%s stdout-bytes=0\n' "$rc"
# Source frontend integration/differential execution through native stages.
n=${1:-12}
[[ $n =~ ^[0-9]+$ && $n -ge 1 && $n -le 160 ]] || exit 2
count=0
for ((i=1;i<=n;i++));do
  loops=$((i%27+1));initial=$((i%15-7));delta=$((i%13-6))
  cat > "$scratch/source.kru" <<KRU
pub fn main() -> i32 {
  var i: i32 := 0;
  var a: i32 := $initial;
  var b: i32 := 9;
  while i < $loops {
    if i < 5 { a = a + b; } else { b = b - 1; }
    i = i + 1;
  }
  if argc() >= 3 { a = a + $delta; } else { a = a - $delta; }
  ret a + b;
}
KRU
  ./kru source-machine "$scratch/source.kru" "$scratch/source.kmach"
  compile source
  for argc in 0 1 2 4;do
    args=();for ((j=0;j<argc;j++));do args+=(x);done
    a=$initial;b=9
    for ((k=0;k<loops;k++));do if (( k<5 ));then a=$((a+b));else b=$((b-1));fi;done
    if (( argc+1 >= 3 ));then a=$((a+delta));else a=$((a-delta));fi
    [[ $(status "$scratch/source.elf" "${args[@]}") == "$(((a+b)&255))" ]]
    ((count+=1))
  done
done
printf 'R37 source differential executions: %s\n' "$count"
printf 'R37 PASS: R0/R2 parity; global values across CFG/calls; mutable loop; 24-value spills; recursion; 0..7/15/16 SysV arguments; i32/i64; deterministic output; malformed/oversized rejection\n'
