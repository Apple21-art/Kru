#!/usr/bin/env bash
# R58.8: typed Machine IR checks operand uses and canonical ABI call staging.
set -euo pipefail
cd "$(dirname "$0")/../.."
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r588.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
mkdir "$work/blocked"
for tool in cc gcc clang as ld nasm make python python3; do
  printf '#!/bin/sh\nexit 97\n' > "$work/blocked/$tool"
  chmod +x "$work/blocked/$tool"
done
export PATH="$work/blocked:$PATH"
read_u32() { od -An -tu4 -j "$2" -N 4 "$1" | tr -d '[:space:]'; }
status() { local rc;set +e;"$@" >/dev/null 2>&1;rc=$?;set -e;echo "$rc"; }
check_rejected() {
  local input=$1
  printf 'KEEP' > "$work/protected.elf"
  if ./kru machine-build "$input" "$work/protected.elf" >/dev/null 2>&1; then
    echo "accepted corrupted typed machine file $input" >&2; exit 1
  fi
  [[ $(cat "$work/protected.elf") == KEEP ]] || { echo 'failed build overwrote prior file' >&2;exit 1; }
  ((rejected+=1))
}
cat > "$work/operand.kru" <<'KRU'
fn f(a:i64,b:i64)->i64 { let x:=a+2i64; ret x+b }
pub fn main()->i32 { ret cast<i32>(f(40i64,0i64)) }
KRU
./kru typed-machine "$work/operand.kru" "$work/operand.kmach"
./kru machine-build "$work/operand.kmach" "$work/operand.elf"
[[ $(status "$work/operand.elf") == 42 ]]
./kru build "$work/operand.kru" "$work/operand2.elf"
./kru build "$work/operand.kru" "$work/operand3.elf"
cmp "$work/operand2.elf" "$work/operand3.elf"
F=$(read_u32 "$work/operand.kmach" 8);N=$(read_u32 "$work/operand.kmach" 12)
[[ $F == 2 && $N -gt 0 ]]
side=$((16 + F*8 + N*8 + 16))
rejected=0
# Function 1's i64 constant at vreg 2 is changed to u64; its i64 ADD
# still reads it alongside an i64 parameter. Old machine accepted this.
cp "$work/operand.kmach" "$work/bad-bin.kmach"
printf '\003' | dd of="$work/bad-bin.kmach" bs=1 seek="$((side+273+17+2))" conv=notrunc status=none
check_rejected "$work/bad-bin.kmach"
# A callee parameter and the canonical parameter-vreg must agree.
cp "$work/operand.kmach" "$work/bad-param.kmach"
printf '\003' | dd of="$work/bad-param.kmach" bs=1 seek="$((side+273+17+1))" conv=notrunc status=none
check_rejected "$work/bad-param.kmach"
cat > "$work/call.kru" <<'KRU'
fn f(a:i64,b:i64)->i64 { let k:=a+0i64; ret k }
pub fn main()->i32 { ret cast<i32>(f(42i64,0i64)) }
KRU
./kru typed-machine "$work/call.kru" "$work/call.kmach"
./kru machine-build "$work/call.kmach" "$work/call.elf"
[[ $(status "$work/call.elf") == 42 ]]
F=$(read_u32 "$work/call.kmach" 8); N=$(read_u32 "$work/call.kmach" 12)
side=$((16 + F*8 + N*8 + 16))
# Forged callee signature and corresponding formal vreg BOTH say u64.
# The call-site's second source remains i64; old machine accepted it.
cp "$work/call.kmach" "$work/bad-call.kmach"
printf '\003' | dd of="$work/bad-call.kmach" bs=1 seek="$((side+273+1+1))" conv=notrunc status=none
printf '\003' | dd of="$work/bad-call.kmach" bs=1 seek="$((side+273+17+1))" conv=notrunc status=none
check_rejected "$work/bad-call.kmach"
# The historical untyped machine representation remains supported.
./kru source-machine "$work/call.kru" "$work/legacy.kmach"
./kru machine-build "$work/legacy.kmach" "$work/legacy.elf"
# R79's typed algebra passes need not select the same bytes without witnesses.
# Compatibility requires the same observable result, not identical code layout.
[[ $(status "$work/legacy.elf") == 42 ]]
# Cross-width checked conversions must remain available; a failing cast traps.
cat > "$work/trap.kru" <<'KRU'
pub fn main()->i32 { let n := 4_294_967_295u32; ret cast<i32>(n) }
KRU
./kru build "$work/trap.kru" "$work/trap.elf"
[[ $(status "$work/trap.elf") == 101 ]]
echo "R58.8 PASS: two native execution cases, checked cast trap, $rejected new malformed operand/ABI rejections, fail-atomic outputs, deterministic ELF and legacy machine parity; host tools blocked"
