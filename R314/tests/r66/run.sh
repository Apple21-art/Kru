#!/usr/bin/env bash
# First-party R66 SSA leaf inlining: no host C/assembler/Python required.
set -euo pipefail
cd "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
wd=$(mktemp -d "${TMPDIR:-/tmp}/kru-r66.XXXXXXXX")
trap 'rm -rf -- "$wd"' EXIT
cat > "$wd/inline.kru" <<'KRU'
fn square(x:i64)->i64 { ret x*x }
fn sum(a:i64,b:i64)->i64 { ret a+b }
fn direct(x:u64)->u64 { ret x }
fn moved(x:u64)->u64 { let y:=x; ret y }
fn fixed(x:i64)->i64 { ret 42i64 }
fn guarded(x:i64)->i64 { if x > 0i64 { ret x } ret 0i64 }
pub fn main()->i32 {
 assert_equal(square(37i64),1369i64)
 assert_equal(sum(20i64,22i64),42i64)
 assert_equal(direct(18446744073709551615u64),18446744073709551615u64)
 assert_equal(moved(12345678901234567890u64),12345678901234567890u64)
 assert_equal(fixed(999i64),42i64)
 assert_equal(guarded(5i64),5i64)
 ret 0
}
KRU
./kru typed-hir "$wd/inline.kru" "$wd/before.hir"
./kru typed-ssa "$wd/inline.kru" "$wd/after.ssa"
count_calls(){
 local file=$1 start=$2 f n i op count=0
 f=$(od -An -tu4 -j "$((start+8))" -N4 "$file")
 n=$(od -An -tu4 -j "$((start+12))" -N4 "$file")
 start=$((start+16+8*f))
 for ((i=0;i<n;i++));do
   op=$(od -An -tu1 -j "$((start+8*i))" -N1 "$file")
   if (( op == 5 ));then count=$((count+1));fi
 done
 printf '%d' "$count"
}
before=$(count_calls "$wd/before.hir" 0)
after=$(count_calls "$wd/after.ssa" 32)
(( before >= after+5 && after >= 1 )) || { printf 'R66 bad inline count %d -> %d\n' "$before" "$after" >&2;exit 1; }
./kru build "$wd/inline.kru" "$wd/inline.elf"
"$wd/inline.elf"
cat > "$wd/trap.kru" <<'KRU'
fn divide(a:i64,b:i64)->i64 { ret a/b }
pub fn main()->i32 { ret cast<i32>(divide(11i64,0i64)) }
KRU
./kru build "$wd/trap.kru" "$wd/trap.elf"
set +e
"$wd/trap.elf" >"$wd/trap.out" 2>"$wd/trap.err"
rc=$?
set -e
[[ $rc == 101 ]] || { echo "R66 division trap returned $rc" >&2;exit 1; }
grep -q 'kru:' "$wd/trap.err" || { echo 'R66 panic missing kru diagnostics' >&2;exit 1; }
cat > "$wd/min-overflow.kru" <<'KRU'
fn divide(a:i64,b:i64)->i64 { ret a/b }
pub fn main()->i32 { ret cast<i32>(divide((0i64-9223372036854775807i64-1i64),(0i64-1i64))) }
KRU
./kru build "$wd/min-overflow.kru" "$wd/min-overflow.elf"
set +e
"$wd/min-overflow.elf" >"$wd/min-overflow.out" 2>"$wd/min-overflow.err"
rc=$?
set -e
[[ $rc == 101 ]] || { echo "R66 MIN / -1 returned $rc" >&2;exit 1; }
grep -q 'kru:' "$wd/min-overflow.err" || { echo 'R66 overflow panic missing diagnostics' >&2;exit 1; }
mkdir "$wd/block"
for tool in cc gcc clang as ld nasm make python python3;do
 printf '#!/bin/sh\nexit 97\n' > "$wd/block/$tool";chmod +x "$wd/block/$tool"
done
PATH="$wd/block:$PATH" ./kru build "$wd/inline.kru" "$wd/no-host.elf"
"$wd/no-host.elf"
printf 'R66 native PASS: %s -> %s source calls, 64-bit assertions, divide-by-zero/MIN-overflow panic and no-host native bootstrap\n' "$before" "$after"
