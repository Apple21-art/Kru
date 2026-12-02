#!/usr/bin/env bash
# R39 native integration: no host assembler, linker, compiler or interpreter.
set -euo pipefail
cd "$(dirname "$0")/../.."
scratch=$(mktemp -d build/.r39-test.XXXXXXXX)
trap 'rm -rf -- "$scratch"' EXIT
fail(){ echo "R39 FAIL: $*" >&2;exit 1; }
status(){ local result;set +e;"$@" >/dev/null 2>&1;result=$?;set -e;printf '%d' "$result"; }
cat > "$scratch/strength.kru" <<'KRU'
fn score(x:i32,y:i32,z:i32)->i32 {
 var a:=x*3;var b:=y*5;var c:=z*9;
 ret ((a^b)+c)+(a*b);
}
pub fn main()->i32 {ret score(17,-21,13);}
KRU
./kru build "$scratch/strength.kru" "$scratch/strength.elf"
[[ $(status "$scratch/strength.elf") == 46 ]] || fail strength-reduction
cat > "$scratch/bitmask.kru" <<'KRU'
fn bit(x:i32)->i32 {if (x & 8) == 8 {ret x+9;}else{ret x-3;}}
fn sign(x:i32)->i32 {if (x & -2147483648) == -2147483648 {ret 5;}ret 7;}
pub fn main()->i32 {ret bit(24)+bit(5)+sign(-27)+sign(127);}
KRU
./kru build "$scratch/bitmask.kru" "$scratch/bitmask.elf"
[[ $(status "$scratch/bitmask.elf") == 47 ]] || fail bitmask
cat > "$scratch/mask_liveness.kru" <<'KRU'
fn probe(x:i32)->i32 {
 var value:=x & 8;
 if value==8 {ret value+x;}
 ret value+4;
}
pub fn main()->i32 {ret probe(24)+probe(3);}
KRU
./kru build "$scratch/mask_liveness.kru" "$scratch/mask_liveness.elf"
[[ $(status "$scratch/mask_liveness.elf") == 36 ]] || fail value-live-after-branch
cat > "$scratch/not_same.kru" <<'KRU'
fn probe(x:i32)->i32 {if (x & 8)==4 {ret 77;}ret 21;}
pub fn main()->i32 {ret probe(8);}
KRU
./kru build "$scratch/not_same.kru" "$scratch/not_same.elf"
[[ $(status "$scratch/not_same.elf") == 21 ]] || fail mismatched-mask
cat > "$scratch/badshift.kru" <<'KRU'
pub fn main()->i32 {ret 42<<32;}
KRU
./kru build "$scratch/badshift.kru" "$scratch/badshift.elf"
[[ $(status "$scratch/badshift.elf") == 101 ]] || fail checked-immediate-shift
./kru source-machine "$scratch/bitmask.kru" "$scratch/a.kmach"
./kru machine-build "$scratch/a.kmach" "$scratch/a.elf"
./kru source-machine "$scratch/bitmask.kru" "$scratch/b.kmach"
cmp "$scratch/a.kmach" "$scratch/b.kmach"
./kru machine-build "$scratch/b.kmach" "$scratch/b.elf"
cmp "$scratch/a.elf" "$scratch/b.elf"
./kru native-bootstrap >/dev/null
printf 'R39 PASS: integer LEA, general single-bit TEST fusion, liveness, safe fallbacks, checked shift, deterministic native output and bootstrap\n'
