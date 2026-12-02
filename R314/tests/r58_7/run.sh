#!/usr/bin/env bash
# R58.7: typed Machine IR provenance, compatibility and fail-atomic validation.
set -euo pipefail
cd "$(dirname "$0")/../.."
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r587.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
mkdir "$work/blocked"
for cmd in cc gcc clang as ld nasm make python python3;do
  printf '#!/bin/sh\nexit 97\n' > "$work/blocked/$cmd"
  chmod +x "$work/blocked/$cmd"
done
export PATH="$work/blocked:$PATH"
rc(){ local e;set +e;"$@" >/dev/null 2>&1;e=$?;set -e;printf '%s' "$e"; }
cat > "$work/test.kru" <<'KRU'
fn f(a:i64,b:u32)->i64 { ret a + cast<i64>(b) }
pub fn main()->i32 { ret cast<i32>(f(5_000_000_000i64,42u32)-5_000_000_000i64) }
KRU
./kru typed-machine "$work/test.kru" "$work/typed.kmach"
./kru source-machine "$work/test.kru" "$work/legacy.kmach"
[[ $(head -c 8 "$work/typed.kmach") == KRMACH60 ]]
[[ $(head -c 8 "$work/legacy.kmach") == KRMACH31 ]]
core=$(wc -c < "$work/legacy.kmach")
# Exact instruction-core preservation; extra F*273 bytes are verified metadata.
head -c "$core" "$work/typed.kmach" > "$work/core.kmach"
printf KRMACH31 | dd of="$work/core.kmach" bs=1 seek=0 conv=notrunc status=none
cmp "$work/core.kmach" "$work/legacy.kmach"
[[ $(( $(wc -c < "$work/typed.kmach") - core )) == $((16+2*273)) ]]
./kru machine-build "$work/typed.kmach" "$work/typed.elf"
[[ $(rc "$work/typed.elf") == 42 ]]
./kru machine-build "$work/legacy.kmach" "$work/legacy.elf"
cmp "$work/typed.elf" "$work/legacy.elf"
./kru build "$work/test.kru" "$work/rebuild.elf"
./kru build "$work/test.kru" "$work/rebuild2.elf"
cmp "$work/rebuild.elf" "$work/rebuild2.elf"
[[ $(rc "$work/rebuild.elf") == 42 ]]
printf 'PRESERVE' > "$work/protected"
rejected=0
reject(){
  if ./kru machine-build "$1" "$work/protected" >/dev/null 2>&1;then echo "accepted corrupted type witness $1" >&2;exit 1;fi
  [[ $(cat "$work/protected") == PRESERVE ]] || { echo 'corruption overwrote output' >&2;exit 1; }
  ((rejected+=1))
}
# Sidecar magic, scalar ID validity, function arity type, register type, and
# exact byte count are rejected by the native Machine parser.
cp "$work/typed.kmach" "$work/bad-magic"
printf BADTYP60 | dd of="$work/bad-magic" bs=1 seek="$core" conv=notrunc status=none
reject "$work/bad-magic"
cp "$work/typed.kmach" "$work/bad-return"
printf '\377' | dd of="$work/bad-return" bs=1 seek="$((core+16))" conv=notrunc status=none
reject "$work/bad-return"
cp "$work/typed.kmach" "$work/bad-param"
# Function 1 has i64,u32 parameters; changing its first parameter to zero is illegal.
printf '\000' | dd of="$work/bad-param" bs=1 seek="$((core+16+273+1))" conv=notrunc status=none
reject "$work/bad-param"
cp "$work/typed.kmach" "$work/bad-register"
printf '\377' | dd of="$work/bad-register" bs=1 seek="$((core+16+273+17))" conv=notrunc status=none
reject "$work/bad-register"
cp "$work/typed.kmach" "$work/bad-wide"
# The callee has a native i64 add at virtual register 3; falsely labeling it
# i32 must not pass the native opcode width checker.
printf '\001' | dd of="$work/bad-wide" bs=1 seek="$((core+16+273+17+3))" conv=notrunc status=none
reject "$work/bad-wide"
cp "$work/typed.kmach" "$work/bad-tail"
printf '\000' >> "$work/bad-tail"
reject "$work/bad-tail"
cp "$work/typed.kmach" "$work/bad-truncate"
truncate -s -1 "$work/bad-truncate"
reject "$work/bad-truncate"
# 32 function and loop PHI cases with the new typed-machine witness.
:>"$work/large.kru"
for ((i=1;i<32;i++));do printf 'fn f%d()->i32{ret %d}\n' "$i" "$i" >>"$work/large.kru";done
printf 'pub fn main()->i32{var x:=f31();while x<42{x+=1}ret x}\n' >>"$work/large.kru"
./kru build "$work/large.kru" "$work/large.elf"
[[ $(rc "$work/large.elf") == 42 ]]
./kru typed-machine "$work/large.kru" "$work/large.kmach"
[[ $(head -c 8 "$work/large.kmach") == KRMACH60 ]]
echo "R58.7 PASS: typed Machine ABI and SSA register witnesses, 32 functions/PHIs, $rejected corrupt-wire rejections, deterministic native ELF and legacy core parity; host tools blocked"
