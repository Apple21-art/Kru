#!/usr/bin/env bash
# R65 first-party native integration: 5/6 register arguments and fallback.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r65.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
cat > "$work/test.kru" <<'KRU'
fn high(a0:u64,a1:u64,a2:u64,a3:u64,a4:u64,a5:u64)->u64 {
  ret a1*5u64+a2*7u64+a3*11u64+a4*13u64+a5*17u64
}
fn all(a0:u64,a1:u64,a2:u64,a3:u64,a4:u64,a5:u64)->u64 {
  ret a0*3u64+a1*5u64+a2*7u64+a3*11u64+a4*13u64+a5*17u64
}
fn wide(a0:u64,a1:u64,a2:u64,a3:u64,a4:u64,a5:u64,a6:u64,a7:u64,a8:u64,a9:u64,a10:u64,a11:u64)->u64 {
  ret a0*3u64+a1*5u64+a4*13u64+a5*17u64
}
pub fn main()->i32 {
  assert_equal(wide(1u64,2u64,3u64,4u64,5u64,6u64,7u64,8u64,9u64,10u64,11u64,12u64),180u64)
  assert_equal(high(1u64,2u64,3u64,4u64,5u64,6u64),242u64)
  assert_equal(all(1u64,2u64,3u64,4u64,5u64,6u64),245u64)
  ret 0
}
KRU
./kru build "$work/test.kru" "$work/test.elf"
"$work/test.elf"
mkdir "$work/blocked"
for tool in cc gcc clang make as ld python python3 nasm;do
 printf '#!/bin/sh\nexit 97\n' > "$work/blocked/$tool"
 chmod +x "$work/blocked/$tool"
done
PATH="$work/blocked:$PATH" ./kru build "$work/test.kru" "$work/no-host.elf"
"$work/no-host.elf"
echo 'R65 native PASS: five-live six-register entry, six-live fallback, no host compiler'
