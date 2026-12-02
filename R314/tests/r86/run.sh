#!/usr/bin/env bash
# R86 release gate: first-party native compilation, no host toolchain.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap
work=$(mktemp -d "${TMPDIR:-/tmp}/kru-r86.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
cat > "$work/encoding.kru" <<'KRU'
fn seven(x:i64)->i64 { ret x*7i64 }
fn sixteen(x:u64)->u64 { ret x*16u64 }
fn negative(x:i64)->i64 { ret x*(0i64-1i64) }
fn plus(x:u32)->u32 { ret x+127u32 }
fn subtract(x:u32)->u32 { ret x-128u32 }
fn mask(x:u32)->u32 { ret x&127u32 }
fn each(x:u32)->u32 { ret x^127u32 }
pub fn main()->i32 {
 assert_equal(seven(1234567i64),8641969i64)
 assert_equal(sixteen(65536u64),1048576u64)
 assert_equal(negative(7i64),(0i64-7i64))
 assert_equal(plus(4294967295u32),126u32)
 assert_equal(subtract(0u32),4294967168u32)
 assert_equal(mask(255u32),127u32)
 assert_equal(each(255u32),128u32)
 ret 0
}
KRU
mkdir "$work/nohost"
for tool in cc gcc clang as ld nasm make python python3;do
  printf '#!/bin/sh\nexit 97\n' > "$work/nohost/$tool"
  chmod +x "$work/nohost/$tool"
done
export PATH="$work/nohost:$PATH"
./kru fast-build "$work/encoding.kru" "$work/direct"
"$work/direct"
./kru build "$work/encoding.kru" "$work/linked"
"$work/linked"
./kru build "$work/encoding.kru" "$work/relinked"
cmp "$work/linked" "$work/relinked"
./kru typed-ssa "$work/encoding.kru" "$work/result.ssa"
./kru ssa-machine "$work/result.ssa" "$work/result.mach"
./kru machine-build "$work/result.mach" "$work/replay"
"$work/replay"
printf 'R86 PASS: portable baseline encodings, native direct/linked/replay, deterministic builds, no host tools\n'
