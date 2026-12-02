#!/usr/bin/env bash
# R68 first-party compiler-only CFG graph-cloning native smoke tests.
set -euo pipefail
cd -- "$(dirname "$0")/../.."
./kru native-bootstrap >/dev/null
wd=$(mktemp -d "${TMPDIR:-/tmp}/kru-r68.XXXXXXXX")
trap 'rm -rf -- "$wd"' EXIT
cat > "$wd/cfg.kru" <<'KRU'
fn graph(a:i64,b:i64)->i64 {
 let s:=a+b
 if s>0i64 { let t:=s*2i64; ret t+3i64 }
 let m:=s-4i64
 let n:=m*3i64
 ret n
}
fn counted(a:i64)->i64 {
 var x:=a
 var i:=0i64
 while i<3i64 { x+=i; i+=1i64 }
 ret x
}
pub fn main()->i32 {
 assert_equal(graph(3i64,4i64),17i64)
 assert_equal(graph((0i64-7i64),2i64),(0i64-27i64))
 assert_equal(counted(20i64),23i64)
 ret 0
}
KRU
# Chained eligibility must not cause SSA->Machine re-optimization.
cat > "$wd/cascade.kru" <<'KRU'
fn inc(x:i32)->i32 { ret x*12+21 }
fn mix(x:i32)->i32 { var y:=inc(x); ret y+x }
fn read()->i32 { var x:=746451237; var i:=0; while i<0 {x=mix(x); i=i+1} ret x }
pub fn main()->i32 { assert_equal(read(),746451237); ret 0 }
KRU
./kru build "$wd/cascade.kru" "$wd/cascade.elf"
"$wd/cascade.elf"
# Map stack-signature actuals without touching the incoming SysV ABI.
cat > "$wd/eight.kru" <<'KRU'
fn combine(a:i64,b:i64,c:i64,d:i64,e:i64,f:i64,g:i64,h:i64)->i64 {
 let x:=a+h
 let y:=x*2i64
 ret y-b
}
pub fn main()->i32 {
 assert_equal(combine(1i64,2i64,3i64,4i64,5i64,6i64,7i64,8i64),16i64)
 ret 0
}
KRU
./kru build "$wd/eight.kru" "$wd/eight.elf"
"$wd/eight.elf"
./kru typed-hir "$wd/cfg.kru" "$wd/original.hir"
./kru typed-ssa "$wd/cfg.kru" "$wd/optimized.ssa"
call_count() {
 local file=$1 offset=$2 nf n i start op count=0
 nf=$(od -An -tu4 -j "$((offset+8))" -N4 "$file")
 n=$(od -An -tu4 -j "$((offset+12))" -N4 "$file")
 start=$((offset+16+nf*8))
 for ((i=0;i<n;i++));do
   op=$(od -An -tu1 -j "$((start+i*8))" -N1 "$file")
   (( op != 5 )) || count=$((count+1))
 done
 printf '%s' "$count"
}
before=$(call_count "$wd/original.hir" 0)
after=$(call_count "$wd/optimized.ssa" 32)
((before >= after+2 && after >= 1)) || { echo "R68 graph clone did not remove calls ($before -> $after)" >&2;exit 1; }
./kru build "$wd/cfg.kru" "$wd/cfg.elf"
"$wd/cfg.elf"
cat > "$wd/trap.kru" <<'KRU'
fn dangerous(a:i64,b:i64)->i64 {
 let q:=a/b
 let s:=a+7i64
 ret s+q
}
pub fn main()->i32 { ret cast<i32>(dangerous(12i64,0i64)) }
KRU
./kru typed-ssa "$wd/trap.kru" "$wd/trap.ssa"
./kru build "$wd/trap.kru" "$wd/trap.elf"
set +e
"$wd/trap.elf" >"$wd/out" 2>"$wd/err"
rc=$?
set -e
[[ $rc == 101 ]] || { echo "R68 suppressed an observable panic: $rc" >&2;exit 1; }
grep -q 'kru:' "$wd/err" || { echo 'R68 panic lacks kru diagnostics' >&2;exit 1; }
mkdir "$wd/block"
for tool in cc gcc clang as ld nasm make python python3;do
 printf '#!/bin/sh\nexit 97\n' >"$wd/block/$tool";chmod +x "$wd/block/$tool"
done
PATH="$wd/block:$PATH" ./kru build "$wd/cfg.kru" "$wd/nohost.elf"
"$wd/nohost.elf"
echo "R68 native PASS: CFG branches, multiple returns, safe loop fallback, observable traps; $before -> $after calls; no host tools"
