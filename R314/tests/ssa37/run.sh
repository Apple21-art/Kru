#!/usr/bin/env bash
# Native reconstruction and end-to-end SSA regression; no development tools.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru bootstrap >/dev/null
scratch=$(mktemp -d build/.ssa37-test.XXXXXXXX)
trap 'rm -rf -- "$scratch"' EXIT
status(){ local rc;set +e;"$@" >/dev/null 2>&1;rc=$?;set -e;printf '%d' "$rc"; }
fail(){ echo "SSA37 FAIL: $*" >&2;exit 1; }
b(){ local val;printf -v val '%03o' "$(( $1 & 255 ))";printf '%b' "\\$val"; }
w(){ b "$1";b "$(( $1 >> 8 ))"; }
d(){ w "$1";w "$(( $1 >> 16 ))"; }
rec(){ b "$1";b "$2";b "$3";b "$4";d "$5"; }
hdr(){ printf KRHIR037;d "$1";d "$2"; }
fn(){ w "$1";w "$2";d "$3"; }
./kru seed-build compiler/ssa/ssa37.elf.hex "$scratch/r0.elf"
./kru image-build compiler/ssa/ssa37.bundle.hex "$scratch/r2.elf"
cmp "$scratch/r0.elf" "$scratch/r2.elf"
compiler=${SSA37_COMPILER:-$scratch/r0.elf}
./kru image-build compiler/frontend/source37.bundle.hex "$scratch/front.elf"
./kru image-build compiler/machine/machine37.bundle.hex "$scratch/backend.elf"
check(){
 "$scratch/front.elf" < "$scratch/$1.kru" > "$scratch/$1.hir"
 "$compiler" < "$scratch/$1.hir" > "$scratch/$1.ssa"
 "$compiler" < "$scratch/$1.hir" > "$scratch/repeat.ssa"
 cmp "$scratch/$1.ssa" "$scratch/repeat.ssa"
 "$compiler" < "$scratch/$1.ssa" > "$scratch/$1.mach"
 "$scratch/backend.elf" < "$scratch/$1.mach" > "$scratch/$1.elf"
 chmod +x "$scratch/$1.elf"
 [[ $(status "$scratch/$1.elf") == "$2" ]] || fail "$1 result"
}
cat > "$scratch/loop.kru" <<'KRU'
fn fact(n: i32) -> i32 { if n < 2 { ret 1; } ret n*fact(n-1); }
pub fn main() -> i32 {
 var a := 1; var b := 2; var i := 0;
 while i < 5 { var t := a; a=b; b=t; i=i+1; }
 ret a*10+b+fact(5);
}
KRU
check loop 141
phis=$(od -An -tu4 -j16 -N4 "$scratch/loop.ssa")
[[ $phis -ge 3 ]] || fail missing-loop-PHIs
cat > "$scratch/branch.kru" <<'KRU'
pub fn main() -> i32 { var x := argc(); if x < 4 { x=21; } else { x=3; } ret x; }
KRU
check branch 21
cat > "$scratch/wrap.kru" <<'KRU'
fn mul(a: i32,b: i32)->i32 { ret a*b; }
pub fn main()->i32 { if mul(65536,65536) { ret 71; } ret mul(65536,65536)+19; }
KRU
check wrap 19
cat > "$scratch/control.kru" <<'KRU'
pub fn main()->i32 {
 var x := 0; var sum := 0;
 while x < 8 { x=x+1; if x == 2 { continue; } if x == 7 { break; }
  if x && (x < 4 || x == 6) { sum=sum+x; }
 }
 ret sum;
}
KRU
check control 10
# A join reads v1 undefined on its false edge: SSA must reject atomically.
{ hdr 1 6;fn 0 6 1;rec 8 0 0 0 4;rec 1 1 0 0 7;rec 7 0 0 0 4
  rec 1 2 0 0 99;rec 6 1 0 0 0;rec 6 0 0 0 0
} > "$scratch/undefined.hir"
set +e
"$compiler" < "$scratch/undefined.hir" > "$scratch/bad.out" 2>/dev/null
rc=$?
set -e
[[ $rc == 1 && ! -s $scratch/bad.out ]] || fail undefined-edge
# Unreachable undefined reads are pruned, while unreachable shapes stay checked.
{ hdr 1 3;fn 0 3 0;rec 1 0 0 0 29;rec 6 0 0 0 0;rec 6 253 0 0 0; } > "$scratch/dead.hir"
"$compiler" < "$scratch/dead.hir" > "$scratch/dead.ssa"
"$compiler" < "$scratch/dead.ssa" > "$scratch/dead.mach"
[[ $(wc -c < "$scratch/dead.mach") == 40 ]] || fail unreachable-pruning
# Corrupt a reachable SSA use, a PHI incoming value and the reserved header.
for what in use edge reserved;do
 case $what in
 use) cp "$scratch/dead.ssa" "$scratch/corrupt.ssa";off=188;;
 edge) cp "$scratch/loop.ssa" "$scratch/corrupt.ssa";off=$(( $(wc -c < "$scratch/corrupt.ssa")-4 ));;
 reserved) cp "$scratch/loop.ssa" "$scratch/corrupt.ssa";off=28;;
 esac
 printf '\377' | dd of="$scratch/corrupt.ssa" bs=1 seek="$off" conv=notrunc 2>/dev/null
 set +e
 "$compiler" < "$scratch/corrupt.ssa" > "$scratch/bad.out" 2>/dev/null
 rc=$?
 set -e
 [[ $rc == 1 && ! -s $scratch/bad.out ]] || fail "corrupt-$what"
done
# Overflow must be checked before copying the HIR witness or publishing bytes.
{ printf KRHIR037;dd if=/dev/zero bs=8192 count=1 2>/dev/null; } > "$scratch/oversized"
set +e
"$compiler" < "$scratch/oversized" > "$scratch/bad.out" 2>/dev/null
rc=$?
set -e
[[ $rc == 1 && ! -s $scratch/bad.out ]] || fail oversized
printf 'SSA37 native: R0=R2, loop/swap PHIs, recursion, branch/argc, i32 multiply, control flow, undefined edge, pruning, corruption, bounds passed\n'
